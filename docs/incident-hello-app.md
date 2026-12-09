# Incident postmortem: hello-app failed to start

**Date:** December 9, 2026
**Duration:** about 15 minutes (11:00–11:15)
**Status:** Resolved

## Summary

After a simulated deploy, hello-app would not start, so its health endpoint was unreachable. Three separate faults blocked startup: a start script without execute permission, a config file the app's user couldn't read, and another process holding the app's port. Each was found with standard Linux tools and fixed without running the app as root.

## Impact

- `http://localhost:8080/health` did not return the app's response.
- Anyone (or any monitor) calling port 8080 reached the wrong program: a stray file server sharing `/tmp`.

## Timeline

| Time | Event |
|---|---|
| 11:06 | Deploy completes (lab setup script runs) |
| 11:08 | `start.sh` fails with "Permission denied"; fixed |
| 11:10 | App crashes reading its config: "Permission denied"; fixed |
| 11:12 | App fails to start; log shows "Address already in use" on 8080 |
| 11:15 | Stray process stopped; app starts on 8080 |
| 11:16 | `curl /health` returns `{"status": "ok", "app": "hello-app"}` |

## Root causes

| # | Symptom | How it was found | Root cause |
|---|---|---|---|
| 1 | `start.sh`: Permission denied | `ls -l` showed `-rw-r--r-- root root` | The start script had no execute permission |
| 2 | App crashed: `Permission denied: '/etc/hello-app/config'` | `ls -l` showed `-rw------- root root`; `whoami` showed the app runs as `emma` | The config was readable only by root, but the app runs as a normal user |
| 3 | App exited with "Failed to start" | `tail` on the app log showed `Address already in use`; `ss -tlnp` showed PID 222866; `ps` showed a root-owned `python3 -m http.server` | A leftover test server was holding port 8080 |

## Fixes

1. `sudo chmod +x /opt/hello-app/start.sh` gave `755`: anyone can run it, only root can change it. Not `777`, which would let any user rewrite a script that gets run at startup.
2. `sudo chgrp emma` plus `sudo chmod 640` on the config: root keeps ownership, and the app's group can read it. This follows least privilege; running the app with `sudo` was rejected as a fix.
3. `sudo kill 222866` stopped the stray server with a normal stop (not `kill -9`), then the app started.

## Prevention

- The deploy script should set file ownership and permissions explicitly instead of relying on defaults.
- Run the app as a systemd service, so it starts once, restarts on failure, and port conflicts show up immediately in `journalctl`.
- Don't leave test servers running on production ports, and check with `ss -tlnp` before deploying.
- Run `healthcheck.sh` after every deploy, and fail the deploy if it returns 1.

## Lessons learned

- **The health check had its own bug.** The first version of the process check (`pgrep -f app.py`) matched the health-check script itself, so it reported the app as running while it was down. Changed to match `python3 app.py`. Monitoring needs testing too: check it fails when it should.
- **Starting the app twice created false alarms.** Running `start.sh` while the app was already running added "Address already in use" errors to the log, which tripped the log check even though the app was healthy. Check with `pgrep` first, or let systemd manage the process.
- **Logs are history.** The log check now looks only at recent lines, so fixed problems don't keep failing it.