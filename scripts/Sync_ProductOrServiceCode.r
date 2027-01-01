
###############################################################
# Sync FPDStypetable.ProductOrServiceCode with repo version
# Also syncs FPDSTypeTable.AgencyID (Agency_AgencyID.csv) and
# Contractor.ParentContractor (vendor/Lookup_ParentID.csv), at the end.
# Run from the repository root (where the .Rproj is).
#
# AI CONTRIBUTION: 2027-01-01, Claude (Opus 5.5) fixed bugs in
# update_repo_cols() and update_sql_table(), fixed the two calls to
# update_repo_cols(), and added the Contractor.ParentContractor section.
# Not run against SQL Server (needs a login); update_repo_cols() and the
# ParentID section were tested offline on a simulated SQL table.
################################################################
library(dplyr)
library(tidyr)
library(tidyverse)
library(csis360)
library(readr)
library(sqldf)
library(odbc)
library(askpass)
library(DBI)
library(askpass)

if(!exists("login"))
  login<-askpass("Please enter the login account")
if(!exists("pwd"))
  pwd<-askpass("Please enter the account password")

con <- dbConnect(odbc(),
                 Driver = "SQL Server",
                 Server = "vmsqldiig.database.windows.net",
                 Database = "CSIS360",
                 UID = login,
                 PWD =pwd)


repoPSC<-read_csv("ProductOrServiceCodes.csv",na = "NULL")
sqlPSC<-dbReadTable(con,  name = SQL('"FPDSTypeTable"."ProductOrServiceCode"'))

#New Columns
newcols<-colnames(sqlPSC)[!colnames(sqlPSC) %in% colnames(repoPSC)]
if(length(newcols)>0){
  newcolsPSC<-sqlPSC[,c(newcols,"ProductOrServiceCode")]
  repoPSC<-left_join(repoPSC, newcolsPSC)
}

newcols<-colnames(repoPSC)[!colnames(repoPSC) %in% colnames(sqlPSC)]
if(length(newcols)>0){
  newcolsPSC<-repoPSC[,c(newcols,"ProductOrServiceCode")]
  sqlPSC<-left_join(sqlPSC, newcolsPSC)
}

colnames(repoPSC)[!colnames(repoPSC) %in% colnames(sqlPSC)]

repoPSC<-rbind(repoPSC,sqlPSC[!sqlPSC$ProductOrServiceCode %in% repoPSC$ProductOrServiceCode,])
repoPSC<-repoPSC[order(repoPSC$ProductOrServiceCode),]

write_csv(repoPSC,file = "ProductOrServiceCodes.csv", na="NULL")

update_repo_cols<-function(repo,sql,pk,colnames=NA,fill_SQL_na=TRUE){
  order<-colnames(repo)
# all() so this works when colnames is a vector of several names, not just NA
if(all(is.na(colnames)))
  # was colnames(df); there is no df here. Only columns both tables have can be updated.
  colnames <- colnames(sql)[colnames(sql) != pk & colnames(sql) %in% colnames(repo)]

for(i in colnames){
  # was sql<-sql[,c(i,pk)], which threw away every other SQL column after the first pass
  sqlcol<-sql[,c(i,pk)]
  # If the csv column is text but SQL's isn't (e.g. Agency dates like 1/10/1988 vs SQL Date),
  # make SQL's text too; otherwise R tries to turn the csv text into dates and fails
  if(is.character(repo[[i]]) & !is.character(sqlcol[[i]]))
    sqlcol[[i]]<-as.character(sqlcol[[i]])
  # [[i]] gives the column itself; repo[,colnames(repo)==i] gives a one-column table in a tibble
  repo$TemporaryHolder<-repo[[i]]
  repo<-repo[,colnames(repo)!=i]
  repo<-left_join(repo,sqlcol,by=pk)
  if(fill_SQL_na & any(is.na(repo[[i]]))){
    repo[[i]][is.na(repo[[i]])]<-repo$TemporaryHolder[is.na(repo[[i]])]
  }
  # When both are text, SQL can write the same number differently from the csv
  # ("31119025.0000" vs "31119025"); keep the csv's version so the file doesn't churn
  if(is.character(repo[[i]]) & is.character(repo$TemporaryHolder)){
    new_num<-suppressWarnings(as.numeric(repo[[i]]))
    old_num<-suppressWarnings(as.numeric(repo$TemporaryHolder))
    same_num<-!is.na(new_num) & !is.na(old_num) & abs(new_num-old_num)<1e-6
    repo[[i]][same_num]<-repo$TemporaryHolder[same_num]
  }
  # Report how many values SQL changed, so the update can be checked in the git diff
  # Compare as text: when the csv column and the SQL column have different types (e.g. text vs
  # date-time), R converts one to the other to compare, and values it can't convert give NA
  changed<-!is.na(repo[[i]]) & (is.na(repo$TemporaryHolder) |
                                  as.character(repo[[i]])!=as.character(repo$TemporaryHolder))
  if(any(changed))
    print(paste(i,":",sum(changed),"values updated from SQL"))
  repo<-repo %>% select(-TemporaryHolder)
}
  repo<-repo[,order]
  repo
}

# code<-"7435"
#  repoPSC$ProductOrServiceArea[repoPSC$ProductOrServiceCode==code]<-'Electronics & Communications'
# repoPSC$ProductsCategory[repoPSC$ProductOrServiceCode==code]<-'Electronics & Communications'
# repoPSC$ProductServiceOrRnDarea[repoPSC$ProductOrServiceCode==code]<-'Electronics & Communications'
# repoPSC$PlatformPortfolio[repoPSC$ProductOrServiceCode==code]<-'Electronics, Comms, & Sensors'
# 
# repoPSC$PlatformPortfolio[repoPSC$IsPossibleSoftwareEngineering=="Other Communication"]<-'Other Comms and Sensors'
colnames(repoPSC)

# The third argument is the key, so name both: PlatformPortfolio had been passed as the key
repoPSC<-update_repo_cols(repoPSC,sqlPSC,pk="ProductOrServiceCode",colnames="PlatformPortfolio")
write_csv(repoPSC,file = "ProductOrServiceCodes.csv", na="NULL")

# summary(factor(sqlPSC$ProductOrServiceCode[sqlPSC$IsPossibleSoftwareEngineering==1]))
# summary(factor(repoPSC$ProductOrServiceCode[repoPSC$IsPossibleSoftwareEngineering==1]))


sqlPSCA<-dbReadTable(con,  name = SQL('"ProductOrServiceCode"."PSCAtransition"'))

update_sql_table<-function(schemaname,tablename,con,df,pk){
# Code initially provided by POSIT Assistant

# Upload repoPSC to a staging table, overwriting any prior run
upload_name<-paste(tablename,"R","Upload",sep="_")
DBI::dbWriteTable(
  conn      = con,
  name      = DBI::Id(schema = schemaname, table = upload_name),  # was uploadname, which doesn't exist
  value     = df,
  overwrite = TRUE,
  row.names = FALSE
)

# Check for columns in the upload table not present in the target table,
# and ALTER the target to add any that are missing.
# sprintf, not paste: only sprintf fills in the %s placeholders
target_cols <- dbGetQuery(con, sprintf("
  SELECT COLUMN_NAME, DATA_TYPE
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = '%s'
    AND TABLE_NAME   = '%s'",
  schemaname, tablename)
)

# Columns of the upload table (this queried the target table again before)
upload_cols <- dbGetQuery(con, sprintf("
  SELECT COLUMN_NAME, DATA_TYPE
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = '%s'
    AND TABLE_NAME   = '%s'",
  schemaname, upload_name)
)

missing_in_target <- upload_cols[
  !upload_cols$COLUMN_NAME %in% target_cols$COLUMN_NAME, ]

if (nrow(missing_in_target) > 0) {
  for (i in seq_len(nrow(missing_in_target))) {
    col   <- missing_in_target$COLUMN_NAME[i]
    dtype <- missing_in_target$DATA_TYPE[i]

    # Map SQL Server base types to safe ALTER TABLE types
    sql_type <- switch(dtype,
      int      = "INT",
      bigint   = "BIGINT",
      float    = "FLOAT",
      real     = "REAL",
      bit      = "BIT",
      date     = "DATE",
      datetime = "DATETIME",
      "NVARCHAR(255)"   # default for character types
    )

    alter_sql <- sprintf(
      "ALTER TABLE [%s].[%s] ADD [%s] %s NULL",
      schemaname,tablename, col, sql_type
    )
    message("Adding missing column to target: ", col, " (", sql_type, ")")
    dbExecute(con, alter_sql)
  }
} else {
  message("No missing columns — target table is up to date.")
}

# Build the UPDATE ... FROM statement dynamically from column names
update_cols <- colnames(df)[colnames(df) != pk]

set_clause <- paste(
  sprintf("t.[%s] = u.[%s]", update_cols, update_cols),
  collapse = ",\n  "
)

# The table names go in through %s like everything else; the old version pasted them
# into the middle of the template, and used update_name, which doesn't exist
sql_update <- sprintf(
  "UPDATE t
SET
  %s
FROM [%s].[%s] t
INNER JOIN [%s].[%s] u
  ON t.[%s] = u.[%s]",
  set_clause, schemaname, tablename, schemaname, upload_name, pk, pk
)

dbExecute(con, sql_update)
}

repoAgency<-read_csv("Agency_AgencyID.csv",na = "NULL")
sqlAgency<-dbReadTable(con,  name = SQL('"FPDSTypeTable"."AgencyID"')) 
sqlAgency<-sqlAgency[,!colnames(sqlAgency)%in% "Unseperated"]

if(any(duplicated(str_trim(sqlAgency$AgencyID))))
  stop("Duplicate AgencyID")

#New Columns
newcols<-colnames(sqlAgency)[!colnames(sqlAgency) %in% colnames(repoAgency) ]
if(length(newcols)>0){
  newcolsAgency<-sqlAgency[,c(newcols,"AgencyID")]
  repoAgency<-left_join(repoAgency, newcolsAgency)
}

newcols<-colnames(repoAgency)[!colnames(repoAgency) %in% colnames(sqlAgency)]
if(length(newcols)>0){
  newcolsAgency<-repoAgency[,c(newcols,"AgencyID")]
  sqlAgency<-left_join(sqlAgency, newcolsAgency)
}
write_csv(repoAgency,file = "Agency_AgencyID.csv", na="NULL")
repoAgency<-rbind(repoAgency,sqlAgency[!sqlAgency$AgencyID %in% repoAgency$AgencyID,])
repoAgency<-repoAgency[order(repoAgency$AgencyID),]
write_csv(repoAgency,file = "Agency_AgencyID.csv", na="NULL")

# was repoPSC<-..., so the update was never written to Agency_AgencyID.csv
repoAgency<-update_repo_cols(repoAgency,sqlAgency,pk="AgencyID")
write_csv(repoAgency,file = "Agency_AgencyID.csv", na="NULL")


  

###############################################################
# Sync Contractor.ParentContractor with vendor/Lookup_ParentID.csv
# Same steps as the Agency section above.
###############################################################
# Read every column as text, so read_csv doesn't reformat dates and numbers when it writes back
repoParent<-read_csv("vendor/Lookup_ParentID.csv",na = "NULL",
                     col_types = cols(.default = col_character()))
sqlParent<-dbReadTable(con,  name = SQL('"Contractor"."ParentContractor"'))

# Turn the SQL values into the same text the csv uses, so unchanged values match:
# bit columns come back as TRUE/FALSE but the csv has 1/0, and dates come back as date-times
for(i in colnames(sqlParent)){
  if(is.logical(sqlParent[[i]])){
    sqlParent[[i]]<-as.character(as.integer(sqlParent[[i]]))
  } else if(inherits(sqlParent[[i]],"POSIXct")){
    # %OS3 cuts off (27.5369 -> 27.536) instead of rounding; adding half a millisecond rounds it
    sqlParent[[i]]<-format(sqlParent[[i]]+0.0005,"%Y-%m-%d %H:%M:%OS3")
  } else {
    sqlParent[[i]]<-as.character(sqlParent[[i]])
  }
}

# SQL Server ignores case, so "Fluor" and "FLUOR" are one ParentID there
if(any(duplicated(toupper(str_trim(sqlParent$ParentID))))){
  # print(), because inside { } a value is only shown when you run that line by itself
  print(sqlParent$ParentID[duplicated(toupper(str_trim(sqlParent$ParentID)))])
  stop("Duplicate ParentID")
}
# R doesn't ignore case, so give repo ParentIDs SQL's spelling before joining
sql_row<-match(toupper(repoParent$ParentID),toupper(sqlParent$ParentID))
repoParent$ParentID[!is.na(sql_row)]<-sqlParent$ParentID[sql_row[!is.na(sql_row)]]

#New Columns
newcols<-colnames(sqlParent)[!colnames(sqlParent) %in% colnames(repoParent)]
if(length(newcols)>0){
  newcolsParent<-sqlParent[,c(newcols,"ParentID")]
  repoParent<-left_join(repoParent, newcolsParent, by="ParentID")
}

# Columns only in the csv (e.g. Top6, IsPreTop6) are kept; they are added to the SQL copy
# only so the new SQL rows below line up with the csv's columns
newcols<-colnames(repoParent)[!colnames(repoParent) %in% colnames(sqlParent)]
if(length(newcols)>0){
  newcolsParent<-repoParent[,c(newcols,"ParentID")]
  sqlParent<-left_join(sqlParent, newcolsParent, by="ParentID")
}

repoParent<-rbind(repoParent,sqlParent[!sqlParent$ParentID %in% repoParent$ParentID,])
repoParent<-update_repo_cols(repoParent,sqlParent,pk="ParentID")
repoParent<-repoParent[order(toupper(repoParent$ParentID)),]
write_csv(repoParent,file = "vendor/Lookup_ParentID.csv", na="NULL")
