# nastia-server

A set of automation scripts designed to run on a Raspberry Pi with Victron Venus OS.

The scripts in this repository provide supporting functionality for RV automation projects detailed in:

- [microfarad-de/inetbox2mqtt](https://github.com/microfarad-de/inetbox2mqtt) (included as a submodule)
- [microfarad-de/fridge-controller](https://github.com/microfarad-de/fridge-controller)


Unless otherwise stated in the source file headers, the contents of this package may be used and distributed under the terms of the _GNU General Public License v3.0_.

## Available Scripts

Below is a list of the provided scripts:

* **Automated system backups:**
  * [`backup-hdd`](sbin/backup-hdd) – Performs incremental backups of the storage drive, similar to Apple Time Machine.
  * [`backup-config`](sbin/backup-config) – Creates a backup of important configuration files.
  * [`backup-sd`](sbin/backup-sd) – Creates an image backup of the Raspberry Pi’s SD card to an external drive.
  * [`backup-files`](bin/backup-files) – Copies a directory to a local or remote SSH location using `rsync`.

* **Dynamic DNS:** [`dyndns`](bin/dyndns) – Updates the server’s public IP address with a Dynamic DNS service.

* **System diagnostics:** [`monitor`](bin/monitor) – Runs nightly diagnostics and emails an automated test report.

* **Fan control:** [`fan`](sbin/fan) – Controls the CPU cooling fan using the Raspberry Pi’s GPIO.

* **Bluetooth serial communication:** [`bt-daemon`](sbin/bt-daemon) – Sends text commands over Bluetooth, receives responses, and monitors the connection, restarting the Bluetooth service if needed.

* **Bluetooth adapter recovery:** [`bt-attach`](sbin/bt-attach) – Called by `bt-daemon`, attaches the onboard Bluetooth chip again if Venus OS failed to do so upon boot.

* **Temperature sensors:** [`sensor-daemon`](sbin/sensor-daemon) – Publishes temperatures read from files (e.g. the CPU temperature) as Victron temperature sensors.

* **Tuya devices:** [`tuya-daemon`](sbin/tuya-daemon) – Controls the F900A Smart Weather Clock via the local network using [`tinytuya`](https://github.com/microfarad-de/tinytuya). Publishes its temperature and humidity as a Victron temperature sensor, and adjusts its brightness to the sunrise and sunset times at the current location. Optionally updates the location of the Tuya home in the Tuya cloud, such that the clock shows the local weather forecast. See [Tuya Clock](#tuya-clock) for the setup instructions.

* **Truma heater:** [`inetbox2mqtt`](https://github.com/microfarad-de/inetbox2mqtt) – Included as a submodule. Communicates with the Truma CP Plus via the LIN bus, provides its settings and values via MQTT and adds the heater to the Victron GUI v2, including temperature sensors and alarms.

* **GPIO control for non-root users:** [`gpio-daemon`](sbin/gpio-daemon) – Reads GPIO states from temporary files and applies them, while writing selected GPIO states to files.

* **Serial console:** [`serial-console`](bin/serial-console) – A serial console using PySerial. Connects to a serial device with configurable baud rate and optional timestamps.

* **Serial command sender:** [`serial-command`](bin/serial-command) – Sends commands over a serial port using PySerial and prints the response.

* **Serial daemon command sender:** [`serial-daemon-cmd`](bin/serial-daemon-cmd) – Sends commands to a device whose serial port is kept open by `bt-daemon` and prints the response.

* **Node-RED diff:** [`nodered-diff`](bin/nodered-diff) – Converts a Git diff of a Node-RED flow into readable diffs of the function nodes.

* **Fridge duty cycle:** [`duty`](bin/duty) – Calculates the average compressor duty cycle from the trace output of the [fridge controller](https://github.com/microfarad-de/fridge-controller).

* **Centralized configuration file:** [`nastia-server.conf`](etc/nastia-server.conf) – Stores configuration parameters for all scripts.

* **Cron job configuration:** [`/etc/cron.d/nastia-server`](etc/cron.d/nastia-server) – Configures the cron jobs periodically executing some of the above scripts.

* **Logrotate configuration:** [`/etc/logrotate.conf`](etc/logrotate.conf) – Configures the log rotation policy used by `logrotate`.

* **Service configurations:** `/service/<service_name>` - Configuration files for starting some of the above scripts as a service via the **daemontools** service supervisor. Services are controlled using the following commands:
   - `svc -u /service/<service_name>`: Start a service
   - `svc -d /service/<service_name>`: Stop a service
   - `svc -t /service/<service_name>`: Restart a service
   - `svstat /service/<service_name>`: Check the service status

## Dependencies

The following tools are included in this repository and linked by `install.sh` (see Installation section below):

* `msmtp`
* `lynx`
* `logrotate`

The compiled binaries of the above tools are provided under the `opt` subdirectory. These binaries have been compiled on a Raspberry Pi 3 B+
running Venus OS version 3.55 (`5.10.110-rpi-venus-4`).

The following Linux packages are not part of Venus OS version 3.67 or later and are installed by `install.sh` using `opkg`:

* `git`
* `zstd`
* `bc`

All required Python modules are part of Venus OS Large, except for `speedtest-cli`. It is only required for the optional `speed-test` of [`monitor`](bin/monitor), which is disabled by default.

## Installation

1. Clone this repository into `/data/nastia-server` on your Victron Venus OS system.

   ```bash
   opkg update && opkg install git   # Only if git is missing
   git clone --recurse-submodules -b venus-os https://github.com/microfarad-de/nastia-server.git /data/nastia-server
   ```

   For an existing clone, use `git submodule update --init` to download the submodules.

   > **Note:** If `/data/inetbox2mqtt` already exists as a directory, move it away first. The installation script replaces it with a symbolic link to the submodule.

2. Configure the following in the Venus GUI at `http://<rpi_ip_address>`:
   - Enable **MQTT Access** under **Settings > Integrations** (**Settings > Services** in the classic GUI)
   - Enable **Node-RED** under **Settings > Integrations** (**Settings > Venus OS Large features** in the classic GUI)

3. Edit the configuration files:
   - `etc/nastia-server.conf`
   - `opt/inetbox2mqtt/etc/inetbox2mqtt`, see the [inetbox2mqtt documentation](https://github.com/microfarad-de/inetbox2mqtt)
   - `etc/tuya-daemon.local`, see [Tuya Clock](#tuya-clock), also if you don't own this clock

4. Call the installation script:

   ```bash
   /data/nastia-server/install.sh
   ```

   This script will perform the following actions:
   - Create the symbolic link `/data/inetbox2mqtt`
   - Create all of the required symbolic links for the services, tools and configuration files
   - Enable classic Bluetooth, reduce the baud rate of the Bluetooth adapter and disable the `vesmart-server` service, which interferes with RFCOMM communication
   - Disable the SSH password login, provided that an SSH key has been added to `/data/home/root/.ssh/authorized_keys`
   - Enable Node-RED access via plain HTTP, required for avoiding periodic connectivity loss when running the dashboard as a home screen app
   - Call the [installation script of inetbox2mqtt](https://github.com/microfarad-de/inetbox2mqtt#installation), which among others prevents Venus OS from probing unknown serial devices. As a side effect, Victron RS485 cables and serial GPS receivers are no longer detected
   - Install the missing Linux packages
   - Add a call to itself to `/data/rcS.local`, which Venus OS executes upon every boot

   A Venus OS firmware update replaces the root file system and thus removes these changes, while the contents of `/data` are preserved. Calling the script upon every boot restores them automatically. It only changes what is missing, so it is safe to run it repeatedly. The output of the last boot is written to `/data/log/nastia-server/install.log`, which is empty if there was nothing to restore.

   > **Note:** Missing packages are installed in the background as soon as an internet connection is available, which may take several minutes following a firmware update. See `/data/log/nastia-server/packages.log` for the result.

5. Reboot the system.

## Updating

```bash
cd /data/nastia-server
git pull
git submodule update --init
./install.sh
```

Reboot the system or restart the affected services afterwards, since the installation script doesn't restart services which are already running.

Commit changes to a submodule in its own directory first (e.g. `opt/inetbox2mqtt`, on the branch `main`), push them, then commit the new submodule version in this repository.

## Tuya Clock

[`tuya-daemon`](sbin/tuya-daemon) controls the F900A Smart Weather Clock. It is configured in the sections `TUYA` and `F900A SMART WEATHER CLOCK` of [`nastia-server.conf`](etc/nastia-server.conf).

If you don't own this clock, disable the service before calling `install.sh` and remove its `MONITOR_SERVICE` entry from `nastia-server.conf`:

```bash
touch /data/nastia-server/service/tuya-daemon/down
```

Otherwise proceed as follows:

1. Add the clock to the Tuya app, then determine its device ID and local key as described in the [tinytuya documentation](https://github.com/jasonacox/tinytuya#setup-wizard---getting-local-keys).

2. Create the file `etc/tuya-daemon.local` (`chmod 600`) containing the following lines:
   - `<clock name> <device id> <local key>`, the name must match `F900A_NAME`
   - `cloud <access id> <access secret>` (only required if `TUYA_CLOUD = 1`)
   - `home <home id>` (only required if `TUYA_CLOUD = 1`)

3. Provide the current location. It is read via SSH from the file `TUYA_LOCATION_FILE` on `TUYA_LOCATION_HOST`, containing `<latitude> <longitude>`. On a GL.iNet router, this file can be created by [`geolocate_khr`](https://github.com/microfarad-de/gl-inet/blob/main/geolocate_khr), whose header describes how to restrict the SSH key to reading this file. Add the public key of the Raspberry Pi (`~/.ssh/id_rsa.pub`, create it using `ssh-keygen` if missing) to the router, then connect once in order to accept the host key of the router:

   ```bash
   ssh root@<router_ip_address> cat /tmp/location
   ```

   For a fixed location, leave `TUYA_LOCATION_HOST` empty and set `TUYA_LOCATION_DEFAULT`. In this case the Tuya home is not updated.

4. Verify the location and the resulting brightness schedule, this doesn't change any settings:

   ```bash
   /data/nastia-server/sbin/tuya-daemon -n
   ```

> **Note:** The automatic brightness uses the night mode of the clock and overwrites its settings in the Tuya app, which shows the bright part of the day as evening. The clock executes the schedule by itself, thus it keeps dimming if the Raspberry Pi is turned off. Set `F900A_AUTO_BRIGHTNESS = 0` to control the brightness using the Tuya app instead.

## Node-RED Dashboard

The Node-RED flow under `node-red` provides a dashboard for controlling the Truma Combi heater and the fridge, and for displaying the energy and environment data.
See [node-red/README.md](node-red/README.md) for the setup instructions and screenshots.
