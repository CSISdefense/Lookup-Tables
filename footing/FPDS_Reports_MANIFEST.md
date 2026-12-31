# FPDS published reports: manifest

This folder holds the reports the federal government published from FPDS/FPDS-NG and still
serves on SAM.gov Data Bank > Contract Data > Static Reports: <https://sam.gov/reports/awards/static>.
fpds.gov now redirects every URL to sam.gov/contracting.

On 2026-12-31 these files were consolidated here from `Vendor/Data_Raw/FPDS_Reports` (CSISdefense/Vendor),
and the duplicate `Lookup-Tables/vendor/Top_100_Contractors_Report_Fiscal_Year_2016.xls` was removed.
None of the files came from the Wayback Machine.

## Top 100 Contractors Reports (FY2006-FY2024)

Each workbook has a `Federal` tab (top 100 vendors government-wide by dollars obligated)
plus one tab per major agency (19 tabs in FY2006, 37-38 in later years). Sheet names vary
between years (for example `DOD(9700)`, `DOD (9700)`, `DoD (9700)`).

Current download URL pattern (public, no sign-in):

`https://sam.gov/api/prod/databank/v1/reports/static/download?fileName=Top_100_Contractors_Report_Fiscal_Year_<YYYY>&fileType=<xls|xlsx>&api_key=null`

Former location: `https://www.fpds.gov/downloads/top_requests/Top_100_Contractors_Report_Fiscal_Year_<YYYY>.<ext>`

| FY | File | Bytes | Source | Retrieved |
|----|------|------:|--------|-----------|
| 2006 | Top_100_Contractors_Report_Fiscal_Year_2006.xls | 288,256 | fpds.gov; cell content identical to SAM.gov copy | by 2017-10 |
| 2007 | Top_100_Contractors_Report_Fiscal_Year_2007.xls | 540,672 | fpds.gov | by 2017-10 |
| 2008 | Top_100_Contractors_Report_Fiscal_Year_2008.xls | 805,888 | fpds.gov | by 2017-10 |
| 2009 | Top_100_Contractors_Report_Fiscal_Year_2009.xls | 827,904 | fpds.gov | by 2017-10 |
| 2010 | Top_100_Contractors_Report_Fiscal_Year_2010.xls | 549,888 | fpds.gov | by 2017-10 |
| 2011 | Top_100_Contractors_Report_Fiscal_Year_2011.xls | 587,264 | fpds.gov | by 2017-10 |
| 2012 | Top_100_Contractors_Report_Fiscal_Year_2012.xls | 598,016 | fpds.gov | by 2017-10 |
| 2013 | Top_100_Contractors_Report_Fiscal_Year_2013.xls | 535,040 | fpds.gov | by 2017-10 |
| 2014 | Top_100_Contractors_Report_Fiscal_Year_2014_v3.xls | 588,288 | fpds.gov; "v3" is the official revision name | by 2017-10 |
| 2015 | Top_100_Contractors_Report_Fiscal_Year_2015.xls | 540,160 | fpds.gov; byte-identical to current SAM.gov copy | by 2017-10 |
| 2016 | Top_100_Contractors_Report_Fiscal_Year_2016.xls | 574,464 | fpds.gov; cell content identical to SAM.gov copy | by 2017-10 |
| 2017 | Top_100_Contractors_Report_Fiscal_Year_2017.xlsx | 286,330 | fpds.gov / SAM.gov | by 2020-08 |
| 2018 | Top_100_Contractors_Report_Fiscal_Year_2018.xls | 671,744 | fpds.gov / SAM.gov | by 2020-08 |
| 2019 | Top_100_Contractors_Report_Fiscal_Year_2019.xlsx | 313,916 | SAM.gov | by 2021-12 |
| 2020 | Top_100_Contractors_Report_Fiscal_Year_2020.xlsx | 330,434 | SAM.gov | by 2021-12 |
| 2021 | Top_100_Contractors_Report_Fiscal_Year_2021.xlsx | 243,904 | SAM.gov; size matches current SAM.gov copy | 2022-12 |
| 2022 | Top_100_Contractors_Report_Fiscal_Year_2022.xlsx | 242,701 | SAM.gov (posted 2023-07-05) | 2026-12-31 |
| 2023 | Top_100_Contractors_Report_Fiscal_Year_2023.xlsx | 243,517 | SAM.gov (posted 2024-06-14) | 2026-12-31 |
| 2024 | Top_100_Contractors_Report_Fiscal_Year_2024.xlsx | 246,698 | SAM.gov (posted 2025-06-06) | 2026-12-31 |

"by YYYY-MM" = first commit containing the file; the exact retrieval date and URL were not recorded.

**FY2015/FY2016 UDC discrepancy.** The copies formerly in the Vendor repo (added 2020-08, "Beta.Sam.gov
transition") differed from the SAM.gov copies in a single cell: the `US Special Operations (97ZS)` tab
named the vendor `UDC USA, INC.` where SAM.gov's copy says `UKRAINIAN DEFENSE CONSULTING LTD.`
(same actions and dollars). The SAM.gov version is treated as official (decision 2026-12-31) and is
the one kept here; the Vendor variants remain in the Vendor repo's git history.

**Dropped duplicates.** Vendor's FY2006-FY2014 copies had the same content as the copies here.
Vendor's `Top_100_Contractors_Report_Fiscal_Year_2019.xls` had the same data as the `.xlsx` apart
from an empty trailing column in two tabs. Both remain in the Vendor repo's git history.

**Gaps.** No Top 100 report exists before FY2006 (SAM.gov's list starts there, and the Wayback
Machine's captures of `fpds.gov/downloads/top_requests/` cover only FY2006-FY2019). FY2025 is
not yet posted as of 2026-12-31; recent years appeared in June or July after the fiscal year ended.

## Federal Procurement Reports (FY1981-FY2007)

- `FEDPROCREPORT_FY1981.pdf` - `FEDPROCREPORT_FY1999.pdf` (FY1988 is in two parts, `-2Q` and `-4Q`).
  `FEDPROCREPORT_FY1991.pdf` (35,389,698 bytes) was downloaded from SAM.gov on 2026-12-31:
  `https://sam.gov/api/prod/databank/v1/reports/static/download?fileName=FEDPROCREPORT_FY1991&fileType=pdf&api_key=null`.
- `FY2000/` - `FY2007/`: `Agency Views.pdf`, `Geographic View.pdf`, `Total Federal View.pdf`.

## Small Business Goaling Reports (FY2005-FY2019)

- `FPDSNG_SB_Goaling_FY_2005.pdf` - `FPDSNG_SB_Goaling_FY_2019.pdf`.
  SAM.gov also has FY2020-FY2025 (file names `SAM_SB_Goaling_FY_2020`, `Small Business Goaling FY 2021`,
  `Small_Business_Goaling_FY22` ... `FY25`), not downloaded here.

Source for these two series (except FEDPROCREPORT FY1991, above): migrated from
`Vendor/Data_Raw/FPDS_Reports`, added there by 2020-08; originally from fpds.gov. Retrieval dates not recorded.
