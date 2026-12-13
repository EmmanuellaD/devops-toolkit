#!/bin/bash
# Usage: ./logreport.sh <log_file>
set -u
# LOG=/var/log/hello-app/app.log

if [ "$#" -ne 1 ]; then
  echo "Usage: ./logreport.sh <log_file>"
  exit 1
fi

LOG="$1"

if [ ! -f "$LOG" ]; then
  echo "Error: No logfile found"
  exit 1
fi

TOTAL=$(wc -l < "$LOG")
OK=$(grep -c '" 200 ' "$LOG")
ERRORS=$(grep -c "ERROR" "$LOG")

echo "Log report for $LOG"
echo "Total lines:    $TOTAL"
echo "Successful requests (200): $OK"
echo "Errors:   $ERRORS"
echo ""
echo "Top 3 errors:" 
grep "ERROR" $LOG | cut -d' ' -f2- | sort | uniq -c | sort -rn | head -3
