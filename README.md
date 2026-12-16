# nastia-server

A collection of home server automation scripts originally developed for Raspberry Pi running Raspbian Stretch. Nastia is the author's daughter's name.

Unless individual source headers specify otherwise, the package is distributed under the _GNU General Public License v3.0_.

## The Scripts

* Media stream:
  * [`photostream`](bin/photostream): Organizes media by EXIF date into monthly folders and removes duplicates.
  * [`dropbox-photos`](bin/dropbox-photos): Imports photos from Dropbox.
  * [`check-images`](bin/check-images): Detects corrupt images.
* Automated system backup:
  * [`backup-hdd`](sbin/backup-hdd): Incremental, Time Machine-style disk backups.
  * [`backup-config`](sbin/backup-config): Backs up system configuration files.
  * [`backup-sd`](sbin/backup-sd): Saves an SD card image to external storage.
  * [`backup-files`](bin/backup-files): Local or remote directory backups via rsync and SSH.
  * [`backup-mysql`](sbin/backup-mysql): Consistent MariaDB / MySQL dumps with retention, optionally imported into a mirror server via SSH.
* Dynamic DNS [`dyndns`](bin/dyndns): Updates the public IP address with the Dynamic DNS provider.
* System diagnostics [`monitor`](bin/monitor): Nightly diagnostics with email reporting.
* Fan control [`fan`](sbin/fan): GPIO-based CPU fan control (`service fan start`).
* UPS control [`ups`](sbin/ups): Monitors the [UPS](http://www.microfarad.de/pi-ups) and handles power failure shutdown (`service ups start`).
* Serial communication over Bluetooth [`bt-daemon`](sbin/bt-daemon): Exchanges text commands over Bluetooth (`service bt-daemon start`).
* Serial console [`serial-cli.py`](lib/serial-cli.py): Configurable serial console with optional timestamps, based on pyserial.
* Ulanzi / [AWTRIX NG](https://blueforcer.github.io/awtrix-ng/):
  * [`stock-ticker`](bin/stock-ticker): Displays stock, ETF, index and cryptocurrency prices from Yahoo Finance in a single scrolling app with color-coded percentage changes and optional absolute prices; optionally switched off while the prices don't change (market closed).
  * [`night-mode`](bin/night-mode): Switches the clock to a still red clock without app rotation during the configured night hours.
  * [`fun-facts`](bin/fun-facts): Asks Claude (Claude Code CLI) for a random fun fact on a configurable topic, in a configurable language, and displays it as a scrolling app with a light bulb icon ([`share/awtrix/icons`](share/awtrix/icons)).
  * [`awtrix.sh`](lib/awtrix.sh): Common library providing AWTRIX NG HTTP API functions.
  * [`awtrix-text.py`](lib/awtrix-text.py): Cleans up text for the clock: one line, typographic quotes and dashes as ASCII, only characters the fonts can draw.

Central configuration is maintained in [`etc/nastia-server.conf`](etc/nastia-server.conf). Most scripts are scheduled through [`etc/cron.d/nastia-server`](etc/cron.d/nastia-server).

## Dependencies

* `sudo apt-get install rsync imagemagick libimage-exiftool-perl lynx msmtp python3 python3-pip speedtest-cli curl jq`
* `sudo pip3 install pyserial yfinance --break-system-packages`
* `backup-mysql`: MariaDB or MySQL client (`mariadb-dump`); for the mirror, root SSH access to the mirror server with `mariadb` installed
* `fun-facts`: [Claude Code](https://claude.com/claude-code) CLI, logged in as the user that runs the script

## Installation

Clone the repository into `/opt/nastia-server` and install the configuration links:

- `sudo ln -s /opt/nastia-server/etc/logrotate.d/nastia-server /etc/logrotate.d/`
- `sudo chown root:root /opt/nastia-server/etc/logrotate.d/nastia-server` (logrotate ignores files not owned by root; repeat if git rewrites the file)
- `sudo ln -s /opt/nastia-server/etc/cron.d/nastia-server /etc/cron.d/`
- `sudo ln -s /opt/nastia-server/lib/systemd/system/* /lib/systemd/system/`

Alternatively, install customized copies of these files.

Copy `etc/nastia-server.conf` to `etc/nastia-server.local` and customize the settings. Values in the local file take precedence over defaults.
