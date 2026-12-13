# DevOps Toolkit
 
Bash scripts for checking and troubleshooting Linux services.
 
## Why this exists
 
When a deploy goes wrong, a team needs to know fast, and ideally without a person checking by hand. `healthcheck.sh` runs the same checks an engineer would run during an outage and returns an exit code that cron jobs and CI/CD pipelines can act on, for example to fail a deploy or roll back automatically.
 
## What it checks
 
| Check | What it tests | Fails when |
|---|---|---|
| Process | The app's process is running (`pgrep`) | No matching process is found |
| Port | Something is listening on the app's port (`ss`) | Nothing is listening |
| HTTP | The health URL responds (`curl`) | The status code is anything other than 200 |
| Logs | Recent log lines contain no errors (`tail` + `grep`) | `ERROR` appears in the last 10 lines |
| Disk | Root filesystem usage (`df`) | Usage is over 80% |
| Memory | Available memory (`free`) | Info only, never fails |
 
## How to use it
 
```bash
./healthcheck.sh <process_name> <port> <health_url> <log_file>
```
 
| Argument | Meaning | Example |
|---|---|---|
| `process_name` | The script the app runs as | `app.py` |
| `port` | The port the app should listen on | `8080` |
| `health_url` | The URL that should return HTTP 200 | `http://localhost:8080/health` |
| `log_file` | The app's log file | `/var/log/hello-app/app.log` |
 
Example:
 
```bash
./healthcheck.sh app.py 8080 http://localhost:8080/health /var/log/hello-app/app.log
```
 
## Example output
 
**Healthy app** (exit code 0):
 
```
[PASS] Process 'python3 app.py' is running
[PASS] Port 8080 is listening
[PASS] http://localhost:8080/health returned HTTP 200
[PASS] No errors in /var/log/hello-app/app.log
[PASS] Disk usage is 3%
[INFO] Memory available: 4313 MB
```
 
**App stopped** (exit code 1):
 
```
[FAIL] Process 'python3 app.py' is NOT running
[FAIL] Nothing is listening on port 8080
[FAIL] http://localhost:8080/health returned HTTP 000 (expected 200)
[PASS] No errors in /var/log/hello-app/app.log
[PASS] Disk usage is 3%
[INFO] Memory available: 4313 MB
```
 
**Run without arguments** (exit code 1):
 
```
Usage: ./healthcheck.sh <process_name> <port> <health_url> <log_file>
```
 
## Exit codes
 
| Code | Meaning |
|---|---|
| `0` | All checks passed |
| `1` | At least one check failed, or the script was run with the wrong arguments |
 
Because the script follows the Linux convention (0 = success), any tool can use it. A CI pipeline can run it after a deploy and stop if it returns 1, and a cron job can run it every few minutes and send an alert on failure.
 
## logreport.sh: log summary

Turns a raw log file into a short report: total lines, successful requests, error count, and the most frequent errors.

```bash
./logreport.sh <log_file>
```

Example:

```
$ ./logreport.sh /var/log/hello-app/app.log
Log report for /var/log/hello-app/app.log
Total lines:    42
Successful requests (200): 33
Errors:   6

Top 3 errors:
      6 ERROR cannot bind port 8080: [Errno 98] Address already in use
```

How it works: `grep` finds the error lines, `cut` removes the timestamps (so identical errors match), then `sort | uniq -c | sort -rn | head -3` counts them and keeps the top 3.

Exits with 1 if no file is given or the file doesn't exist.

## backup.sh: timestamped backups with retention

Creates a compressed backup of a folder, names it with the date and time, and keeps only the newest 5 backups.

```bash
./backup.sh <source_folder> <backup_folder>
```

Example:

```
$ ./backup.sh /etc/hello-app ~/backups
Backup created: /home/emma/backups/backup-2026-12-13_1512.tar.gz
Backups kept:
backup-2026-12-13_1505.tar.gz
backup-2026-12-13_1506.tar.gz
backup-2026-12-13_1507.tar.gz
backup-2026-12-13_1508.tar.gz
backup-2026-12-13_1512.tar.gz
```

- **Timestamps are year-first** (`2026-12-13_1512`), so sorting by name is the same as sorting by date.
- **Retention:** the oldest backups beyond 5 are deleted automatically, so the disk never fills up.
- **Exits with 1** if the source folder is missing or `tar` fails, so a scheduler or pipeline can detect the failure.

### Scheduling with cron

The backup runs every day at 3:15 a.m., with all output saved to a log file:

```
15 3 * * * /home/emma/projects/devops-toolkit/backup.sh /etc/hello-app /home/emma/backups >> /home/emma/backups/backup.log 2>&1
```

| Field | Value | Meaning |
|---|---|---|
| minute | `15` | at minute 15 |
| hour | `3` | at 3 a.m. |
| day / month / weekday | `* * *` | every day |

`>>` appends to the log instead of overwriting it, and `2>&1` captures error messages too, so a failed night is visible the next morning.

## The lab
 
`labs/broken-service/lab-setup.sh` sets up a small Python web app with three faults built in, simulating a broken deploy. I used `healthcheck.sh` and standard Linux tools to find and fix each fault.
 
Root causes, fixes and prevention steps are in the [incident postmortem](docs/incident-hello-app.md).
 
## What I learned
 
- **A check that can't fail is worse than no check.** My first process check used `pgrep -f app.py`, which matched the health-check script itself (its own command line contains "app.py"), so it always passed. Matching `python3 app.py` fixed it.
- **An open port doesn't mean the right app is answering.** During the outage another program held port 8080, so the port check passed while the HTTP check correctly returned 404/000. Layered checks catch what a single check misses.
- **Logs are history, not current state.** Searching the whole log meant old, already-fixed errors kept failing the check. Looking only at recent lines fixed it.
- **A broken check must count as a failure.** When a command inside a check errors, the script should report FAIL, not quietly pass.
 
- **Clean data before counting it.** Every log line has a unique timestamp, so `uniq -c` counted 6 identical errors as 6 different ones until `cut` removed the timestamps.
- **Check a backup by looking inside it.** `tar -tzf` lists what a backup actually contains; a backup you've never opened is a guess.
- **Test code doesn't belong in the real script.** A leftover test loop made the backup script create fake files on every run; reviewing the final script caught it.

## Next steps

- Python CLI tool for API checks and log summaries, with tests
