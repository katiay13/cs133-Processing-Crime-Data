==============================================================================
 CS 131 Final Project: Processing LAPD's Crime Data
 Team: Linux Detectives
 Members: Katia Yarkov, Eric Xu, Frank Lim, Kenny Li
==============================================================================

1. WHAT THIS PROJECT DOES
------------------------------------------------------------------------------
We processed raw LAPD crime records through an inspection, cleaning, and
analysis pipeline built with bash and standard Unix tools. The input is an
instructor-provided version of the LAPD "Crime Data from 2020 to 2024"
dataset that was altered to purposely require more investigation and
cleaning.

The pipeline has 3 stages:

  Inspection: inspect.sh audits the raw dataset, documenting missing
  values, duplicates, outliers, and any delimiter issues.

  Cleaning and standardization: Split into 3 substages (Stages 1-3 in the
  report). 01_clean.sh fixes formatting and converts the file from a
  comma-separated value file to one delimited by tabs; 02_clean.sh
  validates timestamps and statuses; 03_clean.sh normalizes text fields
  and verifies field formats and record counts. Each outputs a log with a
  PASS/FAIL result and a diagnostic on removed or changed rows.

  Analysis: analyze.sh takes the clean dataset and filters rows into
  separate TSVs that show trends in area, time, arrests, crime type, and
  weapon involvement.

Main question:
  When and where does crime peak in Los Angeles from 2020 to 2023, and how
  do weapon involvement and arrest statuses compare across those areas?

Smaller questions:
  - When does crime peak? How many crimes were reported each year, which
    months and hours had the highest counts, and how did crime counts
    change over time?
  - Where does crime peak? Which LAPD areas had the most reported crimes,
    and what were the most common occurrence hours in those areas?
  - What types of crimes are most common? Which crime descriptions appeared
    most frequently, and how common was vehicle theft compared to other
    crimes?
  - How does weapon-code presence compare across areas? What percentage of
    crime records contained a weapon code, and how did those percentages
    differ between LAPD areas?
  - How often did crime records indicate an arrest? What percentage of
    records had an adult or juvenile arrest status, and how did those
    percentages compare across different areas?

All cleaning and transformations are completed on a copy of the raw file,
so the original source data is still intact for future use. You can run
any of the scripts again.


2. WHAT'S IN THE SUBMISSION
------------------------------------------------------------------------------
The ZIP is named linux-detectives-final-project.zip and has one folder
inside it, linux-detectives-final-project/. The dataset is not included.

  Scripts           analyze.sh and scripts/ (inspect.sh, 01_clean.sh,
                    02_clean.sh, 03_clean.sh)
  Analysis output   output/analysis/*.tsv
  Logs              output/log/ (cleaning logs and err.log) and
                    output/inspection.txt
  Report            report.pdf
  README            README.txt (this file as plain text; README.md has
                    the same content)
  Data dictionary   data_dictionary.txt
  Contributions     section 15 of this file and report.pdf
  Tests             tests/
  Notes             docs/

Section 8 lists every file and folder.


3. REQUIREMENTS
------------------------------------------------------------------------------
- bash 4 or newer
- awk, sed, grep, cut, sort, uniq, tr, head, tail, wc, file, mktemp
- We tested on Linux (Ubuntu / WSL) with mawk. No Python is used.
- About 650 MB of free disk space for the intermediate files


4. GETTING THE DATA
------------------------------------------------------------------------------
The dataset isn't included. Use the altered dataset the instructor gave our
team.

This dataset documents crimes reported in Los Angeles, describing the date,
time, location, premises, victim, weapon, and status of each crime. It is
formatted as a comma-delimited file with one header row and fields that
enclose commas in double quotes. Each row represents one reported crime
incident and is identified by the 'DR_NO' field, or the Division of Records
Number. The file holds 1,004,894 records, excluding the header (1,004,895
lines), and 28 fields. Each field is described in the file
'data_dictionary.txt'.

Save it as:

    data/raw/crimes.csv

(Create the folders first with: mkdir -p data/raw)

You can also put it at data/crimes.csv. 01_clean.sh moves it into data/raw/
the first time it runs, but it never changes what's in the file.

The dataset is published by the Los Angeles Police Department (LAPD)
through the Los Angeles Open Data portal and listed on Data.gov:
    https://catalog.data.gov/dataset/crime-data-from-2020-to-present
    https://data.lacity.org/Public-Safety/Crime-Data-from-2020-to-2024/2nrs-mtv8
    https://data.lacity.org/api/v3/views/2nrs-mtv8/export.csv?accessType=DOWNLOAD


5. HOW TO RUN
------------------------------------------------------------------------------
Run these from the project folder (the folder this README is in), in this
order. Each cleaning script reads the output of the one before it, and
analyze.sh reads the output of 03_clean.sh, so cleaning always finishes
before the analysis starts.

    bash scripts/inspect.sh      # inspection
    bash scripts/01_clean.sh     # cleaning 1: CSV->TSV, duplicates, columns
    bash scripts/02_clean.sh     # cleaning 2: dates, times, status codes
    bash scripts/03_clean.sh     # cleaning 3: text fields, final checks
    bash analyze.sh              # analysis

The whole run took about 1.5 to 4 minutes on our test machines. inspect.sh
is the slowest step.

If everything works, you should see:

    Inspection done. See .../output/inspection.txt
    Cleaning part 1 done. See scripts/../data/interim/01_clean_crimes.tsv
    Cleaning part 2 done. See scripts/../data/interim/02_clean_crimes.tsv
    Cleaning part 3 done. See scripts/../data/processed/03_clean_crimes.tsv
    Analysis complete: .../output/analysis
    Input records: 1001929; malformed rows: 0
    Reminder: short DR_NOs are not yet filtered by upstream scripts.

analyze.sh can also take an input file and an output folder:

    bash analyze.sh [INPUT_15_COLUMN.tsv] [OUTPUT_FOLDER]

To look at the results:

    cat output/log/01_clean.log
    column -t -s $'\t' output/analysis/yearly.tsv
    column -t -s $'\t' output/analysis/area_metrics.tsv

For example, yearly.tsv from our run looks like this:

    YEAR  CRIME_COUNT  CHANGE_FROM_PREVIOUS_YEAR_PCT
    2020  199224       N/A
    2021  209375       5.10
    2022  234694       12.09
    2023  231720       -1.27


6. EXIT CODES AND ERRORS
------------------------------------------------------------------------------
  0   Success.
  1   inspect.sh, 01_clean.sh, 02_clean.sh, or 03_clean.sh failed. This
      happens if the raw file is missing or unreadable, if it contains
      internal tabs, escaped quotes, or vertical bars, if a row count or
      field count check fails, or if the previous script's output is
      missing or has the wrong header.
  2   analyze.sh failed because its 15-column input is missing, empty,
      unreadable, or doesn't have the exact header 03_clean.sh writes.

Every script starts with "set -euo pipefail". If a command fails, a variable
is unset, or part of a pipe fails, the script stops with a non-zero exit
code.

Errors go to stderr and to output/log/err.log. Each cleaning log says PASS
or FAIL. On FAIL the script exits 1, and 01_clean.sh and 02_clean.sh keep
their temporary working files so you can see what went wrong.

Bad rows aren't thrown away. They are quarantined or copied onto separate
TSV files in data/interim/ for review.


7. WHAT EACH SCRIPT DOES
------------------------------------------------------------------------------
scripts/inspect.sh  (inspection, reads data/raw/crimes.csv)
  Before cleaning, we inspected the altered crime file with inspect.sh,
  which writes the evidence found into one report. It gathers evidence on
  the structure, data types, inconsistencies, distribution, and outliers of
  all 28 columns. This covers the file format, field counts, missing,
  numeric, and text values for each column, duplicates, DR_NO formats,
  code/description combinations, stray single quotes and extra whitespace,
  date and time formats, the most common times, victim ages, and latitude
  or longitude values equal to 0.
  Output: output/inspection.txt

scripts/01_clean.sh  (cleaning 1)
  Ensures fields are converted to basic formatting before converting data
  from CSV to TSV.
  - Before transforming any data, each row is checked to have no internal
    tabs, escaped quotes, or vertical bars to ensure no errors occur during
    data file conversion. Otherwise, the script is stopped.
  - Carriage returns (\r) are removed.
  - The commas within descriptions are temporarily replaced with a vertical
    bar '|', and the quotes surrounding them are removed using the sed
    command. The dataset is converted to TSV. Vertical bars are converted
    back to commas for later analysis.
  - Single quotes at the start of a field are removed for downstream
    analysis (none were found in this dataset).
  - Duplicate reports described during the data investigation are removed
    from the dataset and quarantined onto a separate TSV to prevent data
    skew and for manual duplicate verification.
  - Each row is verified to have the correct number of fields, and rows
    that don't are rejected and quarantined to a separate TSV file. If
    over 1% of rows are moved to rejected, then the script fails,
    indicating malformed data.
  - Fields not needed in our analysis are dropped (Date Rptd, AREA,
    Rpt Dist No, Part 1-2, Crm Cd, Mocodes, Vict Age, Vict Sex,
    Vict Descent, Premis Cd, Premis Desc, Crm Cd 1 to Crm Cd 4, LOCATION,
    Cross Street, LAT, and LON), improving downstream processing speed,
    lowering memory use, and improving clarity.
  - The transformed dataset is checked for any quotes, tabs, vertical bars,
    and field counts before moving on to the next stage of cleaning.
  Output: data/interim/01_clean_crimes.tsv
          data/interim/01_duplicate_crimes.tsv
          data/interim/01_rejected_crimes.tsv
  Log:    output/log/01_clean.log

scripts/02_clean.sh  (cleaning 2)
  Normalizes dates, times, and status and appends each to new cleaned
  fields. The output of 01_clean.sh is used as input.
  - 'DATE OCC' is split by whitespace into year, month, and day, and each
    part is validated. A special condition is checked to account for leap
    years. Values that fail are marked 'UNKNOWN'.
  - Times with a length shorter than 4 are zero-padded, and all times are
    validated based on military time (0000-2359 with minutes never
    exceeding 59). Invalid times are marked 'UNKNOWN'.
  - Statuses and their descriptions are validated. If a status code is
    valid but the description is blank, the description is automatically
    filled with the corresponding description and vice versa. Any invalid
    codes or descriptions that aren't corrected are marked 'CC' and
    'UNKNOWN', respectively.
  - The standardized timestamps and statuses are stored in separate fields
    to preserve original timestamps and statuses (15 fields total).
  - Any changed rows are copied onto a separate TSV file for review, with
    fields documenting which fields are unknown and which times were
    zero-padded. Fixed rows are still kept in the working dataset for later
    analysis.
  Output: data/interim/02_clean_crimes.tsv
          data/interim/02_invalid_rows_crimes.tsv
  Log:    output/log/02_clean.log

scripts/03_clean.sh  (cleaning 3)
  Normalizes text fields and validates status and weapon codes with their
  descriptions to ensure one description for every code, and validates
  cleaning.
  - Text fields with leading and trailing spaces are trimmed, and double
    spaces are normalized to single spaces.
  - Rows with fixed spacing, invalid statuses, mismatched or non-numeric
    weapon codes and descriptions, blank area names, and blank crime
    descriptions are copied onto a separate TSV file with an issues field
    describing the issue with each row. These rows are still kept in the
    working dataset for later analysis.
  - Rows without 15 fields are moved to a separate rejected TSV file, and
    the script will fail if any row in the transformed dataset doesn't have
    15 fields or if rows are missing.
  Output: data/processed/03_clean_crimes.tsv   (final cleaned data)
          data/interim/03_flagged_rows_crimes.tsv
          data/interim/03_rejected_rows_crimes.tsv
  Log:    output/log/03_clean.log

analyze.sh  (analysis, reads data/processed/03_clean_crimes.tsv)
  The script reads the 15-column TSV file produced by 03_clean.sh and uses
  the year of occurrence to select records from 2020 through 2023. It uses
  Bash, awk, and sort to filter, group, count, and compare the records, and
  calculates the percentage change in reported crimes between years, the
  percentage of records containing a weapon code, and the percentage of
  records with an adult or juvenile arrest status. The results are written
  to separate TSV files. Additional summary and diagnostic files are
  generated to check record counts and identify possible issues in the
  analysis. It checks for the exact 15-column header and writes to a
  temporary folder first. The results are only moved into place if every
  step worked.


8. DIRECTORY CONTENTS
------------------------------------------------------------------------------
README.txt                  this file (README.md has the same content)
analyze.sh                  analysis
data_dictionary.txt         all 28 raw fields: meaning, type, example, missing
report.pdf                  final written report
scripts/
  inspect.sh                inspection of the raw data
  01_clean.sh               cleaning 1: line endings, CSV->TSV, duplicates
  02_clean.sh               cleaning 2: dates, times, status
  03_clean.sh               cleaning 3: text fields, code/description checks
docs/
  01_clean-and-02_clean-notes.md   detailed notes on 01_clean and 02_clean
  analysis-notes.md                detailed notes on the analysis
tests/
  test_analyze.sh           tests for analyze.sh (counts, rerun, bad input)
  fixtures/clean_crimes_sample.csv  small made-up test input
output/
  inspection.txt            inspection report on the raw data
  log/
    01_clean.log            cleaning 1 checks, counts, PASS/FAIL
    02_clean.log            cleaning 2 checks, counts, PASS/FAIL
    03_clean.log            cleaning 3 checks, counts, PASS/FAIL
    err.log                 run-time errors (empty after a successful run)
  analysis/
    yearly.tsv              crimes per year 2020-2023 and % change
    monthly.tsv             crimes per calendar month (4 years combined)
    year_month.tsv          crimes in each of the 48 months
    hourly.tsv              crimes per hour of day (00-23)
    top_areas.tsv           10 LAPD areas with the most crimes
    top_crime_types.tsv     10 most common crime types
    area_metrics.tsv        per area: crimes, weapon-code %, arrest %
    top_area_peak_hours.tsv busiest hour in each of the top 10 areas
    status_counts.tsv       crimes per case status code
    summary.tsv             rows included/excluded and data-quality counts
    rejected_rows.tsv       malformed rows found by analyze.sh
    run_log.tsv             input file, record counts, assumptions

These get created when the scripts run. They aren't submitted because they
contain the data:
data/raw/crimes.csv         raw dataset (you supply this)
data/interim/               cleaning outputs, plus the duplicate, rejected,
                            invalid, and flagged rows
data/processed/             final cleaned data (03_clean_crimes.tsv)


9. LOGS
------------------------------------------------------------------------------
We keep the cleaning logs separate from the run-time error log.

Each cleaning script outputs a log with a PASS/FAIL result and a diagnostic
on removed or changed rows:
  output/log/01_clean.log   carriage returns, quotes, vertical bars, tabs,
                            field counts, rows in and kept, duplicates
                            removed
  output/log/02_clean.log   unknown years, months, days, times, and
                            statuses, padded times, and sample DR_NOs
  output/log/03_clean.log   rows kept, rejected, and flagged, issue counts,
                            and status/weapon/area checks

The 4,639 under "Leading quotes" in 01_clean.log counts lines with a single
quote anywhere, not leading quotes. None were removed.

output/log/err.log holds errors and FAIL messages from any script.

output/inspection.txt is the inspection report, with evidence for all 28
columns. output/analysis/run_log.tsv and summary.tsv record what the
analysis used and left out.

The logs in this submission come from our final run on the instructor's
altered dataset.


10. DATA PROBLEMS WE FOUND AND WHAT WE DID
------------------------------------------------------------------------------
These counts come from our run on the instructor's altered dataset. The full
details are in output/inspection.txt and output/log/.

  Problem                                     Count      What we did
  ------------------------------------------  ---------  -------------------
  Lines ending in \r (carriage returns)       1,004,894  removed (01_clean)
  Lines with quoted fields (commas inside)    433,153    kept the fields
                                                         whole in CSV->TSV
  Records identical except DR_NO              2,965      removed, quarantined
                                              (2,357     to a separate TSV
                                              repeated)  (01_duplicate)
  Rows without 28 fields after conversion     0          would be rejected
  Exact duplicate rows / duplicate DR_NO      0 / 0      nothing to remove
  DR_NO 4 digits long instead of 9            5          kept; counted in
                                                         summary.tsv (4 fall
                                                         in 2020-2023)
  Status 'UNK', code 'CC' (6) or missing (1)  7          marked 'CC' /
                                                         'UNKNOWN', counted
                                                         as no arrest
  Rows with double spaces (analysis columns)  8,705      normalized to single
                                                         spaces (03_clean)
  Invalid dates or times                      0          would be 'UNKNOWN'
  Single quote at the start of a field        0          would be removed
                                                         (the 4,639 records
                                                         with single quotes
                                                         have them as part of
                                                         the text)

The duplicate records could be valid, since one incident could have
produced multiple records, for example one per victim. However, if our
analysis counts incidents rather than reports, keeping them would inflate
certain statistics. For the short DR_NOs, it's not clear whether these
values were legitimate, shorter IDs or a sign of a malformed record.

After cleaning, 2,965 duplicate-like records were removed from the original
1,004,894 records, leaving 1,001,929 records. The analysis focuses on
crimes that occurred between 2020 and 2023, a total of 875,013 records.

Problems in the columns we don't analyze are reported in
output/inspection.txt but not changed, since 01_clean.sh drops those
columns. The minimum victim age was -4 (269,315 records had an age equal to
or below zero) and the maximum age was 120 (1 record had an age above 100).
There were also blank Vict Sex and Vict Descent values, blank Premis Desc
values, 2,240 records with latitude or longitude equal to 0, and one text
value in 'Crm Cd 3' that held a date-like value with a 3-digit year.

Most of the errors we predicted in our proposal showed up in the data, but
we didn't find any misspelled area, crime, or weapon names or inconsistent
date or time formats. The only text problem was the extra spaces in 8,705
rows.


11. ASSUMPTIONS AND LIMITATIONS
------------------------------------------------------------------------------
- We focused on 2020 through 2023 because the dataset has fewer records for
  2024 (127,567), and comparing against a year that might be incomplete
  could be misleading.
- For arrests, we counted the cleaned status codes AA (Adult Arrest) and JA
  (Juvenile Arrest). An arrest status doesn't necessarily mean the crime was
  solved or that the case ended in a conviction.
- Weapon codes don't always mean a physical weapon was involved, since some
  codes can describe bodily force. A missing weapon code doesn't prove there
  was no weapon either.
- A higher total crime count doesn't by itself mean an area is more
  dangerous, since we didn't account for population size, visitors, or
  other differences between areas.
- The dataset only includes crimes that were reported and recorded, so
  unreported crimes aren't in it. The original reports could also contain
  errors or estimated information, especially for dates and times.
- We removed duplicate-like records during cleaning, even though some of
  them could have been separate reports of similar incidents.
- The CSV->TSV conversion assumes the raw file has no internal tabs,
  escaped quotes, vertical bars, or line breaks inside fields. 01_clean.sh
  checks for the first three and stops if it finds any.


12. HOW THIS MEETS THE WORKFLOW REQUIREMENTS
------------------------------------------------------------------------------
- Logical steps: there are 3 stages: inspection, cleaning (split into 3
  scripts), and analysis.
- Cleaning comes first and is logged: the cleaning scripts run before the
  analysis, and each writes output/log/0N_clean.log.
- Filenames and folders: scripts/, data/raw, data/interim, data/processed,
  output/log, and output/analysis. Cleaning scripts are numbered in the
  order they run.
- How to run: section 5.
- Input files exist: every script stops with an error if its input is
  missing. inspect.sh, 01_clean.sh, 03_clean.sh, and analyze.sh check for
  it before doing anything.
- Assumptions checked: no internal tabs, escaped quotes, or vertical bars
  in the raw file, exact headers, 28/9/15 field counts, row counts that add
  up, plus reports on area names and code/description pairs.
- Malformed data: the scripts detect wrong field counts, invalid dates,
  times, and statuses, code/description mismatches, blanks, and duplicates.
- Clear errors and exit status: see section 6.
- Nothing hidden: every script runs with set -euo pipefail, and bad rows go
  to separate TSV files for review instead of disappearing.
- Intermediate outputs: data/interim/ keeps each cleaning script's output
  and its problem rows.
- Cleaned data and analysis are produced by the scripts:
  data/processed/03_clean_crimes.tsv and output/analysis/*.tsv.
- Safe to rerun: outputs and logs are overwritten, not added to. The one
  exception is err.log, which keeps a history of errors. The raw file is
  only read.
- No personal paths: every path is built from the script's own location.


13. TOOLS USED
------------------------------------------------------------------------------
We only used bash and the Unix tools from class (no Python):

  Shell scripting   bash, variables, functions, conditionals, loops, exit
                    status, set -euo pipefail, trap
  Pipelines         pipes, redirection (>, >>, 2>>), stdin, stdout, stderr
  Filtering         grep, regular expressions, sed, awk, cut, tr
  Aggregation       awk associative arrays, sort, uniq, wc
  File management   mkdir, mv, cp, rm, mktemp
  Reliability       input and header checks, field-count checks, PASS/FAIL
                    logs, temporary files, outputs that are the same on
                    every run


14. REPRODUCING OUR RESULTS
------------------------------------------------------------------------------
1. Unzip the submission and cd into linux-detectives-final-project/
2. Run: mkdir -p data/raw
3. Copy the instructor's altered dataset to data/raw/crimes.csv
4. Run the 5 commands in section 5, in order
5. Check that you get the same numbers we did:
     output/log/01_clean.log      Total rows: 1004894, Rows Kept: 1001929,
                                  Rows with duplicate report: 2965
     output/analysis/run_log.tsv  INPUT_RECORDS 1001929
     output/analysis/summary.tsv  ROWS_IN_2020_TO_2023 875013
     output/analysis/yearly.tsv   same as the example in section 5

Every output is rebuilt from the raw file, so running it again gives the
same results.


15. TEAM CONTRIBUTIONS
------------------------------------------------------------------------------
Katia: Data inspection & integration (scripts/inspect.sh,
data_dictionary.txt)
  Wrote the inspection stage, which examined the overall structure of the
  file and recorded evidence for the cleaning stage. Found and documented
  formatting problems, field counts, missing values, duplicate records,
  outliers, and overall inconsistencies in data, some of which were fixed
  in the cleaning stage. Created the data dictionary, which specifies the
  dataset's fields, meanings, and data types. Also integrated everyone's
  work into one functioning pipeline and updated analyze.sh to read
  03_clean's TSV output.

Frank: Structural & date/time cleaning (scripts/01_clean.sh,
scripts/02_clean.sh)
  Wrote 2 scripts of the cleaning stage: 01_clean and 02_clean, as well as
  their documentation. 01_clean handles the formatting of the data by
  fixing quoted fields with commas and converting the file to TSV. It also
  handles the row duplicates found in the inspection. 02_clean handles the
  data inconsistencies (dates, times, status codes). Both finalize the 15
  columns used in the next steps. Documented cleaning phase of analysis in
  report.

Kenny: Normalization & validation (scripts/03_clean.sh)
  Wrote the normalization part of the cleaning stage. 03_clean fixes
  whitespace inconsistencies in text fields and runs checks on the output
  of 02_clean before passing it to analyze.sh. Rows with the wrong number
  of columns are removed and rows with errors/inconsistencies are flagged
  for review. Also wrote this README.

Eric: Data analysis (analyze.sh, tests/test_analyze.sh)
  Wrote the analysis stage, which reads the cleaned 15-column TSV file
  produced by 03_clean.sh and analyzes crime records from 2020 to 2023.
  Used Bash, awk, and sort to calculate yearly, monthly, and hourly crime
  trends, the most common crime types, and comparisons between LAPD areas,
  including weapon-code presence and arrest-status percentages. The script
  also validates the input structure and generates summary and diagnostic
  files that point out problems in the data. Also tested the script against
  sample data and the full cleaned dataset, and documented the analysis
  process and findings for the final report.
