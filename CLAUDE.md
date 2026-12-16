# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Home server automation scripts for a Raspberry Pi, deployed in place at `/opt/nastia-server`
(this checkout is the live installation). Mostly Bash, with a few Python helpers in `lib/`.
The README lists the scripts and the install steps.

There is no build, lint or test suite. To check a change, run the script directly (e.g.
`bin/stock-ticker`) and look at its log in `$CFG_LOG_DIR` (`/var/log/nastia-server/<script>.log`).
`bash -n <script>` is a syntax check; `shellcheck` is not installed.

## Layout

- `bin/` - scripts run as user `pi`; `sbin/` - scripts run as root (backups, fan, UPS).
- `lib/` - shared shell libraries and Python helpers. `bin/common.sh` and `sbin/common.sh`
  are symlinks to `lib/common.sh`.
- `etc/nastia-server.conf` - default configuration (committed, placeholder values).
  `etc/nastia-server.local` - the real settings and secrets, gitignored; never commit it.
- `etc/cron.d/nastia-server` - schedule, linked into `/etc/cron.d`; disabled jobs are
  commented out. `lib/systemd/system/` - units for the daemons (`fan`, `ups`, `bt-daemon`, `init`).

## How a script is built

Every script follows the same skeleton; copy an existing one (`bin/stock-ticker`,
`bin/night-mode`) for a new script:

1. `DIR=$(dirname $(readlink -f "$BASH_SOURCE"))` then `source "$DIR/common.sh"`, which
   loads `lib/semaphore.sh`, `lib/config.sh`, `lib/log.sh` and `lib/awtrix.sh`.
2. Read settings into locals from `CFG_*` variables.
3. Define local `infoLog` / `warningLog` / `errorLog` wrappers around `_infoLog` etc.
4. Take a semaphore (`semaphoreLock "$CFG_TMPFS_DIR/<script>.lock"`, released via `trap`)
   so overlapping cron runs exit instead of running twice.
5. Run `main` and exit with `EXIT_CODE` (set to 1 by the warning/error wrappers).

### Configuration (`lib/config.sh`)

`key = value` lines are parsed from `nastia-server.conf`, then `nastia-server.local`
(which wins). Each key becomes both `CFG_<key>` and `<key>`; scripts use the `CFG_` form.
Inline `#` comments and surrounding quotes are stripped. Lists are indexed keys
(`MONITOR_TEST[0] = ...`) that become Bash arrays; multi-field entries are split with
`read -r a b <<< "${CFG_X[i]}"`. Prefix new settings by feature (all AWTRIX settings start
with `AWTRIX_`) and add them, documented, to `nastia-server.conf`.

To change a setting's value for this installation (a topic list, a model, colours, hours, ...),
edit `nastia-server.local`, never the committed defaults in `nastia-server.conf`. A key in
`.local` replaces the whole `.conf` value, so for a list (e.g. `AWTRIX_FUN_FACTS_TOPICS`) copy
the full list into `.local` and change it there. Edit `.conf` only for new settings or new
defaults that belong in the repo.

### Logging (`lib/log.sh`)

`_printLog text prefix logfile mode`, where `mode` combines letters: `e` echo to stdout,
`d` append to the script's own log, `c` also append to the common log (`CFG_INFO_LOG`,
`CFG_WARNING_LOG`, `CFG_ERROR_LOG`), `p` add the prefix in the dedicated log, `+` skip the
log semaphore. `bin/monitor` reads the common logs nightly and emails them, so use `c` only
for things worth the daily report; transient failures that the next cron run retries are
logged without `c` (see the comment in `bin/stock-ticker`).

### AWTRIX NG (`lib/awtrix.sh`)

`awtrix*` functions wrap the clock's HTTP API (`awtrixPushApp`, `awtrixNotify`,
`awtrixSetSettings`, ...) at `CFG_AWTRIX_HTTP_URL`, using curl with the configured timeouts.
The `awtrix` skill has the device-level details.

## Conventions

- New source files carry the same GPL v3 header block as the existing ones.
- Update `README.md` (script list, dependencies) when adding a script or a dependency.
