# Keeps the FPDS column definitions in step, using Contract.FPDS as the reference.
#
# Covers:
#   SQL Server: Contract.FPDS, ErrorLogging.FPDSdeleted, ETL.FPDSdelta,
#               ETL.FPDSdeltaOutdatedDuplicate, ETL.source_procurement_transaction
#   ImportAids: ETL_FPDSdelta_sizetype.csv, ETL_Postgres_sizetype.csv
#
# The tables use three naming schemes (CSIS names in Contract.FPDS, USAspending download
# names in ETL.FPDSdelta, Postgres names in ETL.source_procurement_transaction), so columns
# are matched through ImportAids/NameConversion.csv and ImportAids/PostgresNameConversion.csv.
#
# Rules:
#   * Text columns in the other tables are at least as wide as in Contract.FPDS, and nvarchar
#     where Contract.FPDS is. Whole-number columns are at least as large a type.
#   * ErrorLogging.FPDSdeleted copies Contract.FPDS, and ETL.FPDSdeltaOutdatedDuplicate copies
#     ETL.FPDSdelta: each column is at least as wide as in what it copies.
#   * Each size/type CSV uses its table's type. Its text sizes are widened to the Contract.FPDS
#     size where narrower (any stricter limit is kept otherwise), and never exceed the table's.
#   * Nothing in a table is ever narrowed, and Contract.FPDS itself is never changed: change it
#     first, then run this to carry the change everywhere else.
#   * Missing columns and other type differences are reported, not fixed, since many are by design.
#
# Usage, from the scripts directory with an open SQL Server connection vmcon:
#   source("FPDS_column_sync.R")
#   sync<-check_fpds_column_sync(vmcon, path="..")
#   View(sync$problems)                      #everything out of step
#   fix_fpds_column_sync(sync, path="..")    #writes Output/FPDS_column_sync.sql, updates the CSVs
# Then review and run Output/FPDS_column_sync.sql in SQL Server, and commit the CSV changes.
# Without a connection (con=NULL) the tables are read from the sql/*.Table.sql scripts,
# which may be out of date.

fpds_sync_sources<-function() data.frame(
  source=c("Contract.FPDS","ErrorLogging.FPDSdeleted","ETL.FPDSdelta",
           "ETL.FPDSdeltaOutdatedDuplicate","ETL.source_procurement_transaction",
           "ETL_FPDSdelta_sizetype.csv","ETL_Postgres_sizetype.csv"),
  kind=c("table","table","table","table","table","csv","csv"),
  #How this source's column names translate to Contract.FPDS names (NA: same names)
  name_file=c(NA,NA,"NameConversion.csv","NameConversion.csv","PostgresNameConversion.csv",
              "NameConversion.csv","PostgresNameConversion.csv"),
  #The table this one copies or describes, column for column (rows are in dependency order)
  copy_of=c(NA,"Contract.FPDS",NA,"ETL.FPDSdelta",NA,
            "ETL.FPDSdelta","ETL.source_procurement_transaction"),
  stringsAsFactors=FALSE)

fpds_char_types<-c("varchar","nvarchar","char","nchar")
fpds_int_rank<-c(tinyint=1,smallint=2,int=3,bigint=4)

#Columns of one SQL table: from the database if con is given, otherwise from sql/<table>.Table.sql
read_fpds_table_columns<-function(source, con=NULL, path="."){
  schema<-sub("\\..*","",source)
  table<-sub("^[^.]*\\.","",source)
  if(!is.null(con)){
    cols<-DBI::dbGetQuery(con, paste0(
      "SELECT COLUMN_NAME AS colname, DATA_TYPE AS type, CHARACTER_MAXIMUM_LENGTH AS size,
              NUMERIC_PRECISION AS num_precision, NUMERIC_SCALE AS num_scale,
              IS_NULLABLE AS nullable
       FROM INFORMATION_SCHEMA.COLUMNS
       WHERE TABLE_SCHEMA='",schema,"' AND TABLE_NAME='",table,"'
       ORDER BY ORDINAL_POSITION"))
    if(nrow(cols)==0) stop(paste("No columns found for",source))
    cols$nullable<-cols$nullable=="YES"
    cols$type<-tolower(cols$type)
    cols$size<-as.integer(cols$size)
    cols$num_precision<-as.integer(cols$num_precision)
    cols$num_scale<-as.integer(cols$num_scale)
    return(cols)
  }
  file<-file.path(path,"sql",paste0(source,".Table.sql"))
  x<-readLines(file, warn=FALSE)
  start<-grep("^CREATE TABLE",x)[1]
  end<-start+grep("^\\)",x[-(1:start)])[1]
  x<-x[(start+1):(end-1)]
  m<-regmatches(x, regexec("^\\s*\\[([^]]+)\\]\\s+\\[([A-Za-z0-9]+)\\](\\(([^)]*)\\))?", x))
  ok<-lengths(m)>0
  m<-do.call(rbind,m[ok])
  arg<-gsub(" ","",m[,5])
  cols<-data.frame(colname=m[,2], type=tolower(m[,3]), size=NA_integer_,
                   num_precision=NA_integer_, num_scale=NA_integer_,
                   nullable=!grepl("NOT NULL",x[ok]), stringsAsFactors=FALSE)
  char<-cols$type %in% fpds_char_types
  cols$size[char]<-ifelse(tolower(arg[char])=="max",-1L,suppressWarnings(as.integer(arg[char])))
  dec<-cols$type %in% c("decimal","numeric") & arg!=""
  cols$num_precision[dec]<-as.integer(sub(",.*","",arg[dec]))
  cols$num_scale[dec]<-as.integer(ifelse(grepl(",",arg[dec]),sub(".*,","",arg[dec]),"0"))
  cols
}

#Columns listed in an ImportAids size/type CSV
read_fpds_sizetype<-function(file, path="."){
  x<-read.csv(file.path(path,"ImportAids",file), strip.white=TRUE,
              stringsAsFactors=FALSE, colClasses="character")
  size<-ifelse(tolower(x$varcharsize)=="max","-1",x$varcharsize)
  data.frame(colname=x$colname, type=tolower(x$destinationtype),
             size=suppressWarnings(as.integer(size)),
             num_precision=NA_integer_, num_scale=NA_integer_, nullable=NA,
             stringsAsFactors=FALSE)
}

#Contract.FPDS name (lower case) for each column name; unmapped names keep their own name
fpds_name_key<-function(colname, name_file, path="."){
  key<-tolower(colname)
  if(is.na(name_file)) return(key)
  m<-read.csv(file.path(path,"ImportAids",name_file), stringsAsFactors=FALSE)
  src<-tolower(gsub("\\[|\\]","",trimws(m$SourceVariableName)))
  dest<-tolower(gsub("\\[|\\]","",trimws(m$CSISvariableName)))
  keep<-!duplicated(src)
  i<-match(key, src[keep])
  ifelse(is.na(i), key, dest[keep][i])
}

#Size comparisons where -1 means max
fpds_size_less<-function(a, b) !is.na(a) & !is.na(b) & a!=-1 & (b==-1 | a<b)
fpds_size_min<-function(a, b) ifelse(is.na(b), a, ifelse(is.na(a), b,
                                     ifelse(a==-1, b, ifelse(b==-1, a, pmin(a,b)))))

fpds_type_def<-function(type, size, num_precision, num_scale){
  ifelse(type %in% fpds_char_types & !is.na(size), paste0(type,"(",ifelse(size==-1,"max",size),")"),
         ifelse(type %in% c("decimal","numeric") & !is.na(num_precision),
                paste0(type,"(",num_precision,",",num_scale,")"), type))
}

#Reads every source and works out what each column should be (new_type, new_size)
check_fpds_column_sync<-function(con=NULL, path="."){
  s<-fpds_sync_sources()
  if(is.null(con))
    warning("No connection: reading the tables from sql/*.Table.sql, which may be out of date")
  cols<-list()
  for(k in seq_len(nrow(s))){
    x<-if(s$kind[k]=="csv") read_fpds_sizetype(s$source[k], path) else
      read_fpds_table_columns(s$source[k], con, path)
    x$size[!x$type %in% fpds_char_types]<-NA
    x$source<-s$source[k]
    x$key<-fpds_name_key(x$colname, s$name_file[k], path)
    x$lname<-tolower(x$colname)
    cols[[k]]<-x
  }
  cols<-do.call(rbind,cols)
  cols$new_type<-cols$type
  cols$new_size<-cols$size
  cols$ref_source<-NA_character_
  cols$ref_colname<-NA_character_
  cols$issue<-NA_character_
  note<-function(i, issue, ref_source, ref_colname){
    cols$issue[i]<<-ifelse(is.na(cols$issue[i]), issue, paste(cols$issue[i], issue, sep="; "))
    cols$ref_source[i]<<-ref_source
    cols$ref_colname[i]<<-ref_colname
  }
  #Widen row i so it holds everything in row r (both already in cols)
  #Other type differences are reported for copies only: across naming schemes they are usually
  #deliberate (codes held as text in the import tables, bits in Contract.FPDS).
  widen<-function(i, r, ref_source, is_copy){
    t<-cols[i,]; f<-cols[r,]
    if(t$new_type %in% fpds_char_types & f$new_type %in% fpds_char_types){
      if(t$new_type %in% c("varchar","char") & f$new_type %in% c("nvarchar","nchar")){
        cols$new_type[i]<<-paste0("n",t$new_type)
        note(i, paste("varchar where",ref_source,"is nvarchar"), ref_source, f$colname)
      }
      if(fpds_size_less(t$new_size, f$new_size)){
        cols$new_size[i]<<-f$new_size
        note(i, paste("narrower than",ref_source), ref_source, f$colname)
      }
    } else if(t$new_type %in% names(fpds_int_rank) & f$new_type %in% names(fpds_int_rank)){
      if(fpds_int_rank[t$new_type]<fpds_int_rank[f$new_type]){
        cols$new_type[i]<<-f$new_type
        note(i, paste("smaller number type than",ref_source), ref_source, f$colname)
      }
    } else if(t$new_type=="date" & f$new_type=="datetime2")
      note(i, paste("date where",ref_source,"keeps the time"), ref_source, f$colname)
    else if(is_copy & t$new_type!=f$new_type)
      note(i, paste("type differs from",ref_source), ref_source, f$colname)
  }

  fpds_rows<-which(cols$source=="Contract.FPDS")
  missing<-list()
  for(k in seq_len(nrow(s))){
    src<-s$source[k]
    if(src=="Contract.FPDS") next
    rows<-which(cols$source==src)
    if(s$kind[k]=="table"){
      #Tables follow Contract.FPDS through the name files...
      if(is.na(s$copy_of[k])){
        for(i in rows){
          r<-fpds_rows[cols$key[fpds_rows]==cols$key[i]]
          if(length(r)>0) widen(i, r[1], "Contract.FPDS", FALSE)
        }
      } else {
        #...and copies follow what they copy
        ref<-which(cols$source==s$copy_of[k])
        for(i in rows){
          r<-ref[cols$lname[ref]==cols$lname[i]]
          if(length(r)>0) widen(i, r[1], s$copy_of[k], TRUE) else
            note(i, paste("not in",s$copy_of[k]), s$copy_of[k], NA)
        }
      }
    } else {
      #CSVs take their table's type, and the Contract.FPDS size where there is one
      ref<-which(cols$source==s$copy_of[k])
      for(i in rows){
        r<-ref[cols$lname[ref]==cols$lname[i]]
        if(length(r)==0){
          note(i, paste("not in",s$copy_of[k]), s$copy_of[k], NA)
          next
        }
        r<-r[1]
        want_type<-cols$new_type[r]
        f<-fpds_rows[cols$key[fpds_rows]==cols$key[i]]
        fpds_size<-if(length(f)>0 && cols$type[f[1]] %in% fpds_char_types) cols$size[f[1]] else NA_integer_
        if(want_type %in% fpds_char_types){
          #Wide enough for Contract.FPDS, keeping any stricter limit the CSV already has...
          want_size<-cols$size[i]
          if(is.na(want_size)) want_size<-fpds_size_min(fpds_size, cols$new_size[r])
          if(fpds_size_less(want_size, fpds_size)) want_size<-fpds_size
          #...but no wider than the table, or the upload itself fails
          want_size<-as.integer(fpds_size_min(want_size, cols$new_size[r]))
        } else want_size<-NA_integer_
        if(cols$new_type[i]!=want_type)
          note(i, paste("type differs from",s$copy_of[k]), s$copy_of[k], cols$colname[r])
        if(!identical(cols$new_size[i], want_size)){
          by_fpds<-!is.na(fpds_size) && identical(want_size, fpds_size)
          note(i, if(by_fpds) "narrower than Contract.FPDS" else paste("size differs from",s$copy_of[k]),
               if(by_fpds) "Contract.FPDS" else s$copy_of[k],
               if(by_fpds) cols$colname[f[1]] else cols$colname[r])
        }
        cols$new_type[i]<-want_type
        cols$new_size[i]<-want_size
      }
    }
    #Columns of the copied table that this one lacks (reported only)
    if(!is.na(s$copy_of[k])){
      ref<-cols[cols$source==s$copy_of[k],]
      for(n in setdiff(ref$lname, cols$lname[rows]))
        missing[[length(missing)+1]]<-data.frame(source=src, missing_column=ref$colname[ref$lname==n][1],
                                                 in_source=s$copy_of[k], stringsAsFactors=FALSE)
    }
  }
  missing<-if(length(missing)>0) do.call(rbind,missing) else
    data.frame(source=character(), missing_column=character(), in_source=character())

  cols$current<-ifelse(cols$type %in% fpds_char_types | !is.na(cols$size),
                       fpds_type_def(cols$type, cols$size, cols$num_precision, cols$num_scale), cols$type)
  cols$target<-fpds_type_def(cols$new_type, cols$new_size, cols$num_precision, cols$num_scale)
  cols$fixable<-cols$new_type!=cols$type | !mapply(identical, cols$new_size, cols$size)
  problems<-cols[!is.na(cols$issue), c("source","colname","current","target","issue",
                                       "ref_source","ref_colname","fixable")]
  rownames(problems)<-NULL

  cat(sum(problems$fixable),"columns to fix,",sum(!problems$fixable),"to check by hand,",
      nrow(missing),"missing columns\n")
  if(nrow(problems)>0) print(table(problems$source, ifelse(problems$fixable,"fix","check")))
  invisible(list(columns=cols, problems=problems, missing=missing))
}

#Writes ALTER statements for the tables and updates the CSVs in place
fix_fpds_column_sync<-function(sync, path=".", fix_csv=TRUE,
                               sql_file=file.path(path,"Output","FPDS_column_sync.sql")){
  s<-fpds_sync_sources()
  cols<-sync$columns
  ch<-cols[cols$fixable,]

  #SQL for the tables
  tbl<-ch[ch$source %in% s$source[s$kind=="table"],]
  sql<-character()
  if(nrow(tbl)>0){
    full<-paste0("[",sub("\\..*","",tbl$source),"].[",sub("^[^.]*\\.","",tbl$source),"]")
    null<-ifelse(is.na(tbl$nullable) | tbl$nullable, "NULL", "NOT NULL")
    sql<-paste0("ALTER TABLE ",full," ALTER COLUMN [",tbl$colname,"] ",tbl$target," ",null,
                "; -- was ",tbl$current)
    dir.create(dirname(sql_file), showWarnings=FALSE)
    writeLines(c("-- Written by scripts/FPDS_column_sync.R. Review before running.",
                 "-- An ALTER COLUMN fails if an index uses the column: drop and recreate the index around it.",
                 sql), sql_file)
    cat(length(sql),"table changes written to",sql_file,"\n")
    print(tbl[,c("source","colname","current","target")], row.names=FALSE)
  } else cat("No table changes needed\n")

  #CSV updates, editing only the affected lines so the rest of each file is untouched
  csv<-ch[ch$source %in% s$source[s$kind=="csv"],]
  if(nrow(csv)>0){
    cat("\nCSV changes:\n")
    print(csv[,c("source","colname","current","target")], row.names=FALSE)
    if(fix_csv){
      for(f in unique(csv$source)){
        file<-file.path(path,"ImportAids",f)
        x<-readLines(file, warn=FALSE)
        first<-tolower(trimws(sub(",.*","",x)))
        cf<-csv[csv$source==f,]
        for(i in seq_len(nrow(cf))){
          size<-ifelse(is.na(cf$new_size[i]),"",ifelse(cf$new_size[i]==-1,"max",cf$new_size[i]))
          j<-which(first==cf$lname[i])[1]
          #Keep the original name field and spacing, replace type and size
          parts<-strsplit(x[j],",",fixed=TRUE)[[1]]
          pad<-sub("^(\\s*).*","\\1",parts[2])
          x[j]<-paste0(parts[1],",",pad,cf$new_type[i],",",size)
        }
        writeLines(x, file)
        cat("Updated",file,"\n")
      }
    }
  } else cat("No CSV changes needed\n")

  manual<-sync$problems[!sync$problems$fixable,]
  if(nrow(manual)>0){
    cat("\nCheck by hand (type differences and columns missing from the table they describe):\n")
    print(manual[,c("source","colname","current","issue","ref_colname")], row.names=FALSE)
  }
  if(nrow(sync$missing)>0){
    cat("\nColumns missing from a copy (often by design; add them by hand if needed):\n")
    print(sync$missing, row.names=FALSE)
  }
  invisible(list(changes=ch, sql=sql, manual=manual))
}
