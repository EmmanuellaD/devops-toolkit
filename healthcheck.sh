#!/bin/bash
# Usage: ./healthcheck.sh <process_name> <port> <health_url> <log_file>
set -u
if [ "$#" -ne 4 ]; then
  echo "Usage: ./healthcheck.sh <process_name> <port> <health_url> <log_file>"
  exit 1
fi

PROC="$1"; PORT="$2"; URL="$3"; LOG="$4"
FAILED=0

pass() { echo "[PASS] $1"; }
fail() { echo "[FAIL] $1"; FAILED=1; }

# Check 1: is the process running?
if pgrep -f "python3 $PROC" > /dev/null; then
  pass "Process '$PROC' is running"
else
  fail "Process 'python3 $PROC' is NOT running"
fi
        
# Check 2: is something listening on $PORT?
  if ss -tln | grep -q ":$PORT "; then
    pass "Port $PORT is listening"
  else
    fail "Nothing is listening on port $PORT"
  fi

# Check 3: does $URL return HTTP 200?                
STATUS=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$URL")
  if [ "$STATUS" = "200" ]; then
    pass "$URL returned HTTP $STATUS"
  else
    fail "$URL returned HTTP $STATUS (expected 200)"
  fi

# Check 4: show the last 5 ERROR lines in $LOG,
  if tail -n 10 "$LOG" | grep -q "ERROR"; then
    fail "Errors found in $LOG"
  else
    pass "No errors in $LOG"
  fi

# Check 5: fail if disk usage on / is over 80%       
  USAGE=$(df --output=pcent / | tail -n 1 | tr -dc '0-9')
  if [ "$USAGE" -gt 80 ]; then
     fail "Disk usage is ${USAGE}% (over 80%)"
  else
     pass "Disk usage is ${USAGE}%"
  fi

# Check 6: print how much memory is available         
 free -m | awk '/^Mem:/ {print "memory available is " $7 " MB"}'

# Exit 0 if everything passed, 1 if anything failed
exit $FAILED
