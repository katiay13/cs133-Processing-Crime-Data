# Frank's CS 131 Crime Cleaning

## Integration status (updated after comparing all five branch ZIPs)

This is Frank's clean contribution. Run 01_clean.sh on the raw crime.csv file, then 02_clean.sh 

```text
data/raw/crimes.csv
  -> bash scripts/01_clean.sh  -> data/interim/01_unquoted_crimes.tsv
  -> bash scripts/02_clean.sh  -> data/interim/02_clean_crimes.tsv
```

### Exact input fields

| # | Column | Used for |
|---|---|---|
| 1 | DR_NO | Division of Records Number used to identify crime incidents |
| 2 | Date Rptd | The date the crime incident was reported to the LAPD |
| 3 | DATE OCC | The date the crime incident actually occurred (YYYY MMM DD HH:MM:SS AM/PM) |
| 4 | TIME OCC | The time the crime occurred, recorded in 24-hour military time |
| 5 | AREA | A sequential number (01–21) representing one of the LAPD’s 21 Community Police Stations (Geographic Areas) |
| 6 | AREA NAME | The name of the LAPD Geographic Area/Division |
| 7 | Rpt Dist No | Reporting District Number; a 4-digit code representing a smaller sub-area within a Geographic Area. |
| 8 | Part 1-2 | Indicates whether the offense is a serious Part 1 crime (e.g., homicide, robbery, burglary, vehicle theft) or a lesser Part 2 offense (e.g., simple assault, vandalism, fraud) |
| 9 | Crm Cd | The primary numeric crime code indicating the offense committed (usually matches Crm Cd 1) |
| 10 | Crm Cd Desc | The text description corresponding to Crm Cd |
| 11 | Mocodes | Modus Operandi codes; a space-separated list of 4-digit codes describing activities or methods associated with the suspect in committing the crime |
| 12 | Vict Age | The victim's age in years |
| 13 | Vict Sex | Victim sex code (F = Female, M = Male, X = Unknown)|
| 14 | Vict Descent | Single-letter code denoting the victim's ancestry/descent (e.g., H = Hispanic/Latin/Mexican, W = White, B = Black, O = Other, A = Other Asian, X = Unknown) |
| 15 | Premis Cd | A numeric code identifying the type of structure, vehicle, or location where the crime took place. |
| 16 | Premis Desc | The text description corresponding to Premis Cd |
| 17 | Weapon Used Cd | Numeric code for the type of weapon or force used in the crime (blank if no weapon was involved) |
| 18 | Weapon Desc | The text description corresponding to  Weapon Used Cd  |
| 19 | Status | A 2-letter code indicating the current status of the case investigation (IC = Investigation Continued, AA = Adult Arrest, AO = Adult Other, JA = Juvenile Arrest, JO = Juvenile Other, CC = Unknown status) |
| 20 | Status Desc | The text description corresponding to Status |
| 21 | Crm Cd 1 | Additional crime codes when multiple offenses occur during a single incident, ordered from most serious (Crm Cd 1) to least serious (Crm Cd 4) |
| 22 | Crm Cd 2 | See Crm Cd 1 |
| 23 | Crm Cd 3 | See Crm Cd 1 |
| 24 | Crm Cd 4 | See Crm Cd 1 |
| 25 | LOCATION | The street address of the incident, rounded to the nearest hundred block to protect privacy |
| 26 | Cross Street | The nearest cross street for incidents occurring at or near an intersection |
| 27 | Lat | Latitude coordinates of the incident; missing location data is recorded as (0, 0) |
| 28 | Lon | Longitude coordinates of the incident; missing location data is recorded as (0, 0) |

The script stops if the raw file is missing, or has | or "". It fails validation if there are incorrect field counts, stray quotes, tabs, pipes, or an empty output. 

### Generated files for 01_clean.sh

| File | Purpose |
|---|---|
| `01_clean_crimes.tsv` | Final output. Cleaned crime dataset after first step of cleaning |
| `01_duplicate_crimes.tsv` | Crime incidents recorded multiple times under different DR_NO |
| `01_convert_crimes.tsv` | Temporary working dataset removed after cleaning. Holds dataset with all 28 fields as TSV, before duplicates are removed |
| `01_crimes_no_cr.csv` | Temporary working dataset removed after cleaning. Crime dataset without carriage returns |
| `01_work.csv` | Temporary working dataset removed after cleaning. Converts embedded commas to '\|', and removes double quotes and leading quotes. |
| `01_temp.csv` | Temporary working dataset removed after cleaning. Fixes double quotes. |
| `01_temp.tsv` | Temporary working dataset removed after cleaning. Fixes duplicate crime reports. |
| `01_clean.log` | Log containing validation checks for quotes, '\|', field counts, duplicate counts and a PASS or FAIL result |

### Generated files for 02_clean.sh
| File | Purpose |
|---|---|
| `02_clean_crimes.tsv` | Final output. Cleaned crime dataset after second step of cleaning |
| `01_work.tsv` | Temporary working dataset removed after cleaning. Holds copy of 01_clean_crimes.tsv so that original is not edited. |
| `01_temp.tsv` | Temporary working dataset removed after cleaning. Fixes impossible dates, impossible times, status, and status description and seperates each to individual fields (Dates or times that are impossible are marked "UNKNOWN" and logged) |
| `02_invalid_rows_crimes.csv` | Rows with a "UNKNOWN" field. |
| `02_clean.log` | Log containing validation checks for field counts, diagnostics for known/unknown fields, and inlcudes sample of unknown rows (DR_NO: Fields marked as unknown) |

## Stage 1: Structural & Delimiter Normalization

### 1. Remove legacy line ends
* **Carriage Returns (`\r`):** Strip Windows-style CRLF (`\r\n`) endings to standard Unix LF (`\n`) to prevent trailing `\r` characters from corrupting the final column's values.

### 2. Quote & Delimiter Sanitization (CSV to TSV Conversion)
To safely convert from comma-separated (CSV) to tab-separated (TSV) without splitting on commas inside quoted fields, transformations are applied in the following strict order:

1. **Internal Tabs (`\t`):** Stop if raw file has internal tabs
2. **Escaped Quotes (`\'` / `""`):** Stop if raw file has escaped quotation marks inside string fields to prevent quote-boundary parsing errors. Remove single quotes.
3. **Protect Embedded Commas:** Temporarily replace commas (`,`) located inside double-quoted strings (`"..."`) with a pipe (`|`) placeholder.
4. **Strip Outer Quotes:** Remove enclosing double quotes (`"`) once internal commas are protected.
5. **Convert Delimiter (CSV to TSV):** Replace all remaining structural commas (`,`) with tabs (`\t`).
6. **Restore Embedded Commas:** Convert temporary pipe (`|`) placeholders back to literal commas (`,`) now that tabs define column boundaries.

### 3. Column Pruning & Schema Projection
* **Dropped Columns:** Columns: Date Rptd, AREA, Rpt Dist No, Part 1-2, Crm Cd, Mocodes, Vict Age, Vict Sex, Vict Descent, Premis Cd, Premis Desc, Crm Cd 1 to Crm Cd 4, LOCATION, Cross Street, LAT, and LON were removed due to being out of scope of our research analysis question.

### 4. Duplicate handling and DR_NO
Katia's inspection log reports show that 2,965 rows are
identical across all raw columns except `DR_NO`, across 2,357 groups, plus
five four-digit length `DR_NO` values. These figures are inspection findings,
not evidence that all duplicates are erroneous.

**Duplicate Removal:** Rows with identical values across all non-key fields are deduplicated, retaining one canonical record per duplicate group (logging the preserved identifier via `KEPT_DR_NO`).
* **Retention of 4-Digit `DR_NO` Records:** All five records with four-digit `DR_NO` values are retained in the cleaned output rather than filtered out as invalid keys, as nothing shows they are invalid.

### 5. Post Cleaning Validation
* **Character and field check:** Results in FAIL and error if dataset contains, quotes, pipes, or invalid field amount; otherwise will result in PASS. Failing will not remove temporary working datasets, for further inspection.

### 6. Diagnostics
1. **Rows inputted:** Print amount of rows raw file contained
2. **Rows kept:** Print amount of rows kept from raw
3. **Rows removed:** Print amount of duplicate rows
4. **Rows with quotes, pipes, and number fields:** Print field number, total count of rows with quotes or pipes
5. **PASS/FAIL:** Print pass or fail with reason
6. **Terminal Output:** Print status of cleaning to terminal when finished

## Stage 2: Timestamp and Status Normalization

### 1. Normalization

1. **Normalize Dates:** Split `DATE OCC` to year, month, day and match, remove leading zeros, and validate each using verified variables associated with each. Timestamps not verified are marked "UNKNOWN" by default. Check for leap year special cases.
2. **Normalize Times:** Zero pad time so that each time is 4 digits long (military format). Times with a length longer than 4 are marked "UNKNOWN". Validate times so that none exceed impossible minute or hour marks. Times not verified are marked "UNKNOWN" by default.
3. **Normalize Status:** Validate status codes and matching description using verified variable associated with each. If the code is blank and the description is verified, fill in code with corresponding code, and if the description is blank and the code is verified, fill the description with corresponding status. Statuses codes and their descriptions not verified are marked "UNKNOWN" or "CC" by default.
4. **Record Unknown Fields:** Create field for issues regarding unknown timestamps and statuses. Issues will be seperated with a comma. Issues will be kept in `02__invalid_rows_crimes.tsv`

### 2. Post Cleaning Validation

* **Character and field check:** Results in FAIL if number of fields is invalid; otherwise will result in PASS. Failing will not remove temporary working datasets, for further inspection.

### 3. Diagnostics
1. **Rows inputted:** Print amount of rows `01_clean_crimes.tsv` file contained
2. **Rows with unknowns:** Print amount of rows kept from raw
3. **Sample of rows with unknown fields:** Print DR_NO and issues
4. **PASS/FAIL:** Print pass or fail with reason
5. **Terminal Output:** Print status of cleaning to terminal when finished

### Exact output fields for 01_clean.sh

| New # | Original # | Column | Used for |
|---|---|---|---|
| 1 | 1 | DR_NO | Division of Records Number used to identify crime incidents |
| 2 | 3 | DATE OCC | The date the crime incident actually occurred (YYYY MMM DD HH:MM:SS AM/PM) |
| 3 | 4 | TIME OCC | The time the crime occurred, recorded in 24-hour military time |
| 4 | 6 | AREA NAME | The name of the LAPD Geographic Area/Division |
| 5 | 10 | Crm Cd Desc | The text description corresponding to Crm Cd |
| 6 | 17 | Weapon Used Cd | Numeric code for the type of weapon or force used in the crime (blank if no weapon was involved) |
| 7 | 18 | Weapon Desc | The text description corresponding to  Weapon Used Cd  |
| 8 | 19 | Status | A 2-letter code indicating the current status of the case investigation (IC = Investigation Continued / open case, AA = Adult Arrest, AO = Adult Other / cleared without arrest, JA = Juvenile Arrest, JO = Juvenile Other / cleared without arrest, CC = Unknown status) |
| 9 | 20 | Status Desc | The text description corresponding to Status |

### Exact output fields for 02_clean.sh

| # | Column | Used for |
|---|---|---|
| 1 | DR_NO | Division of Records Number used to identify crime incidents |
| 2 | DATE OCC | The date the crime incident actually occurred (YYYY MMM DD HH:MM:SS AM/PM) |
| 3 | TIME OCC | The time the crime occurred, recorded in 24-hour military time |
| 4 | AREA NAME | The name of the LAPD Geographic Area/Division |
| 5 | Crm Cd Desc | The text description corresponding to Crm Cd |
| 6 | Weapon Used Cd | Numeric code for the type of weapon or force used in the crime (blank if no weapon was involved) |
| 7 | Weapon Desc | The text description corresponding to  Weapon Used Cd  |
| 8 | Status | A 2-letter code indicating the current status of the case investigation (IC = Investigation Continued / open case, AA = Adult Arrest, AO = Adult Other, JA = Juvenile Arrest, JO = Juvenile Other, CC = Unknown status) |
| 9 | 20 | Status Desc | The text description corresponding to Status |
| 10 | YEAR OCC | Year crime occured (May be marked "UNKNOWN") |
| 11 | MONTH OCC | Month crime occured (May be marked "UNKNOWN") |
| 12 | DAY OCC | Day crime occured (May be marked "UNKNOWN") |
| 13 | CLEAN TIME OCC | Time crime occured (May be marked "UNKNOWN") |
| 14 | CLEAN STATUS | Status of crime (May be marked "UNKNOWN") |
| 15 | CLEAN STATUS DESC | Description of status of crime (May be marked "UNKNOWN") |

## Course tools used

Bash `set -euo pipefail`, parameter defaults, input/schema checks, exit codes,
stdout/stderr, and `grep`, `awk` conditions and grouped arrays, `cut` restrict fields, `uniq` field counts, pipelines, `tr` and `sed` delete and replace regular expression, TSV output redirection.