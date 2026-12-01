#!/usr/bin/env bash

#  fixes quoting and line ending issues, converts csv to tsv
#  removes identical rows with different DR_NO
#  does not modify raw file

set -euo pipefail # stops errors, unset vars, and failed pipes

#  Directories
SCRIPT_DIR="$(dirname "$0")"      #  ./scripts
PROJECT_DIR="$SCRIPT_DIR/.."      #  project folder

#  Data paths
RAW="$PROJECT_DIR/data/raw/crimes.csv"
TSV="$PROJECT_DIR/data/interim/01_convert_crimes.tsv"
NOCR="$PROJECT_DIR/data/interim/01_crimes_no_cr.csv"
WORK="$PROJECT_DIR/data/interim/01_work.csv"
TEMP="$PROJECT_DIR/data/interim/01_temp.csv"
TEMPTSV="$PROJECT_DIR/data/interim/01_temp.tsv"
REJECTED="$PROJECT_DIR/data/interim/01_rejected_crimes.tsv"
DUPLICATES="$PROJECT_DIR/data/interim/01_duplicate_crimes.tsv"

OUT="$PROJECT_DIR/data/interim/01_clean_crimes.tsv"

LOG="$PROJECT_DIR/output/log/"      #  Log path

mkdir -p "$PROJECT_DIR/data/raw" "$PROJECT_DIR/data/interim" "$PROJECT_DIR/data/processed" "$LOG"      #  create directories

if [ -f "$PROJECT_DIR/data/crimes.csv" ]; then 
mv "$PROJECT_DIR/data/crimes.csv" "$RAW"      #  moves dataset into raw directory
fi

if [ ! -f "$RAW" ]; then 
echo "Error. Missing Raw file, put crimes.csv in data/raw" | tee -a "$LOG/err.log" >&2
exit 1
fi

DELIMITER=$'\t'
TARGET=',"[^",]*'
MAX_PASSES=20
EXPECTED_FIELDS=28
RESULT=FAIL

HAS_PIPES=$(grep -c '|' "$RAW" || true)
HAS_ESCAPED_QUOTES=$(grep -c '""' "$RAW" || true)
HAS_TABS=$(grep -c "$DELIMITER"  "$RAW" || true)
HAS_CARRIAGE_RETURNS=$(grep -c $'\r' "$RAW" || true)
HAS_LEADING_QUOTES=$(grep -c "'" "$RAW" || true)

if [ "$HAS_PIPES" -ne 0 ] || [ "$HAS_ESCAPED_QUOTES" -ne 0 ] || [ "$HAS_TABS" -ne 0 ]; then
	echo "Error: Raw File contains |, tabs, or \"\", ensure the raw file doesn’t contain these " | tee -a "$LOG/err.log" >&2
exit 1
fi


{

echo "--- Existing | Characters ---"
echo "$HAS_PIPES"      #  check for |
echo '--- Lines Containing Escaped Quotes ("") ---'
echo "$HAS_ESCAPED_QUOTES"    #  check for escaped double quotes
echo '--- Lines Containing Tabs ---'
echo "$HAS_TABS"   #  check for tabs


echo '--- Removed Lines that Contained Carriage Returns ---'
echo "$HAS_CARRIAGE_RETURNS"   #  check for tabs
echo "--- Removed Lines that Contained Leading quotes (') ---"
echo "$HAS_LEADING_QUOTES"   #  check for tabs


tr -d '\r' < "$RAW" > "$NOCR"      #  remove carriage return
mv "$NOCR" "$WORK"      #  move non carriage return to working dataset

PASSES=0      #  count loop passes
while grep -q "$TARGET," "$WORK"; do
	PASSES=$((PASSES+1))
	if [ "$PASSES" -gt "$MAX_PASSES" ]; then      #  prevent infinite loop
		echo "Loop did not finish after $MAX_PASSES passes" >&2
		break
	fi
sed -E "s/($TARGET),/\1|/g" "$WORK" > "$TEMP"      #  replace first comma inside double quotes with | (repeat until none left)
mv "$TEMP" "$WORK"      #  move temp to work for while loop validation
done

sed 's/"//g' "$WORK" > "$TEMP"      #  remove double quotes
sed -E "s/(^|,)'/\1/g" "$TEMP" > "$WORK"      #  removes leading single quotes
tr ',' '\t' < "$WORK" | tr '|' ',' > "$TSV"
CONVERTED_FIELDS=$(awk -F'\t' '{print NF}' "$TSV" | sort -u)

awk -F'\t' -v OFS='\t' -v DUPLICATES="$DUPLICATES" -v REJECTED="$REJECTED" '
NR == 1 {
print; print $0 "\tKEPT_DR_NO" > DUPLICATES
print "LINE", "FIELDS", "ROW" > REJECTED
next
}

NF != 28 {      #  wrong field count means shifted columns, move row out
print NR, NF, $0 > REJECTED
next
}

{
	dupe_row=substr($0, index($0, "\t") + 1)
	if (dupe_row in seen) {
		print $0 "\t" seen[dupe_row] > DUPLICATES
		next
	}
	seen[dupe_row]=$1
	print
}' "$TSV" > "$TEMPTSV"

ROWS_IN=$(awk 'END{print NR-1}' "$TSV")
ROWS_KEPT=$(awk 'END{print NR-1}' "$TEMPTSV")
ROWS_REMOVED=$(awk 'END{print NR-1}' "$DUPLICATES")
echo "Total rows: $ROWS_IN"
echo "Rows Kept: $ROWS_KEPT"
echo "Rows with duplicate report: $ROWS_REMOVED"

cut -s -f1,3,4,6,10,17,18,19,20 "$TEMPTSV" > "$OUT"      #  keeps only needed fields

HAS_QUOTES=$(grep -c '"' "$OUT" || true)
echo "--- Lines Still Containing Quotes ---"
echo "$HAS_QUOTES"
OUT_HAS_PIPES=$(grep -c '|' "$OUT" || true)
echo "--- Lines Still Containing Pipes |  ---"
echo "$OUT_HAS_PIPES"
NUM_FIELDS=$(awk -F'\t' '{print NF}' "$OUT" | sort -u)
echo "--- Distinct Field Counts (Want 9) ---"
awk -F'\t' '{print NF}' "$OUT" | sort | uniq -c

echo; echo "--- Cleaning Validation ---"
if [ "$HAS_QUOTES" -eq 0 ] && [ "$OUT_HAS_PIPES" -eq 0 ] && [ $((ROWS_KEPT + ROWS_REMOVED)) -eq "$ROWS_IN" ] && [ "$ROWS_KEPT" -gt 0 ] && [ "$NUM_FIELDS" -eq 9 ] && [ "$CONVERTED_FIELDS" = "$EXPECTED_FIELDS" ]; then      #  validate for no quotes and correct number of fields
	echo "PASS"
	rm -f "$NOCR" "$WORK" "$TEMP" "$TSV" "$TEMPTSV"
RESULT=PASS
else
	echo "FAIL: Quotes, |,  incorrect number of fields, or rows missing in dataset"
	echo "FAIL: Quotes, |,  incorrect number of fields, or rows missing in dataset" >&2
fi

} > "$LOG/01_clean.log" 2>> "$LOG/err.log"

if [ "$RESULT" =  "PASS" ]; then     
echo "Cleaning part 1 done. See $OUT"
else
	echo "Error. See ${LOG}err.log"
	exit 1
fi
