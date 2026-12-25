# nastia-server

A set of automation scripts designed to run on a Raspberry Pi with Victron Venus OS.

The scripts in this repository provide supporting functionality for RV automation projects detailed in:

- [microfarad-de/inetbox2mqtt](https://github.com/microfarad-de/inetbox2mqtt) (included as a submodule)
- [microfarad-de/fridge-controller](https://github.com/microfarad-de/fridge-controller)


Unless otherwise stated in the source file headers, the contents of this package may be used and distributed under the terms of the _GNU General Public License v3.0_.

## Available Scripts

Below is a list of the provided scripts:

* **Automated system backups:**
  * [`backup-hdd`](https://github.com/microfarad-de/nastia-server/blob/master/sbin/backup-hdd) – Performs incremental backups of the storage drive, similar to Apple Time Machine.
  * [`backup-config`](https://github.com/microfarad-de/nastia-server/blob/master/sbin/backup-config) – Creates a backup of important configuration files.
  * [`backup-sd`](https://github.com/microfarad-de/nastia-server/blob/master/sbin/backup-sd) – Creates an image backup of the Raspberry Pi’s SD card to an external drive.
  * [`backup-files`](https://github.com/microfarad-de/nastia-server/blob/master/bin/backup-files) – Copies a directory to a local or remote SSH location using `rsync`.

* **Dynamic DNS:** [`dyndns`](https://github.com/microfarad-de/nastia-server/blob/master/bin/dyndns) – Updates the server’s public IP address with a Dynamic DNS service.

* **System diagnostics:** [`monitor`](https://github.com/microfarad-de/nastia-server/blob/master/bin/monitor) – Runs nightly diagnostics and emails an automated test report.

* **Fan control:** [`fan`](https://github.com/microfarad-de/nastia-server/blob/master/sbin/fan) – Controls the CPU cooling fan using the Raspberry Pi’s GPIO.

* **Bluetooth serial communication:** [`bt-daemon`](https://github.com/microfarad-de/nastia-server/blob/master/sbin/bt-daemon) – Sends text commands over Bluetooth, receives responses, and monitors the connection, restarting the Bluetooth service if needed.

* **Bluetooth adapter recovery:** [`bt-attach`](https://github.com/microfarad-de/nastia-server/blob/venus-os/sbin/bt-attach) – Called by `bt-daemon`, attaches the onboard Bluetooth chip again if Venus OS failed to do so upon boot.

* **Temperature sensors:** [`sensor-daemon`](https://github.com/microfarad-de/nastia-server/blob/venus-os/sbin/sensor-daemon) – Publishes temperature/humidity sensors as Victron temperature sensors. Supports reading from files (CPU, Truma heater) and Tuya devices, which are read via the local network using [`tinytuya`](https://github.com/microfarad-de/tinytuya). Tuya devices require the file `etc/sensor-daemon.local` (`chmod 600`), containing one line per device: `<name> <device id> <local key>`.

* **GPIO control for non-root users:** [`gpio-daemon`](https://github.com/microfarad-de/nastia-server/blob/master/sbin/gpio-daemon) – Reads GPIO states from temporary files and applies them, while writing selected GPIO states to files.

* **Serial console:** [`serial-cli.py`](https://github.com/microfarad-de/nastia-server/blob/master/lib/serial-cli.py) – A Python-based serial console using PySerial. Connects to a serial device with configurable baud rate and optional timestamps.

* **Serial command sender:** [`serial-command`](https://github.com/microfarad-de/nastia-server/blob/master/bin/serial-command) – Sends commands over a serial port using PySerial and prints the response.

* **Fridge duty cycle:** [`duty`](https://github.com/microfarad-de/nastia-server/blob/venus-os/bin/duty) – Calculates the average compressor duty cycle from the trace output of the [fridge controller](https://github.com/microfarad-de/fridge-controller).

* **Centralized configuration file:** [`nastia-server.conf`](https://github.com/microfarad-de/nastia-server/blob/master/etc/nastia-server.conf) – Stores configuration parameters for all scripts.

* **Cron job configuration:** [`/etc/cron.d/nastia-server`](https://github.com/microfarad-de/nastia-server/blob/master/etc/cron.d/nastia-server) – Configures the cron jobs periodically executing some of the above scripts.

* **Logrotate configuration:** [`/etc/logrotate.d/nastia-server`](https://github.com/microfarad-de/nastia-server/blob/master/etc/logrotate.d/nastia-server) - Configures the log rotation policy used by `logrotate`.

* **Service configurations:** `/service/<service_name>` - Configuration files for starting some of the above scripts as a service via the **runit** service supervisor. Services controlled started using the following commands:
   - `svc -u /service/<servoce_name>`: Start a service
   - `svc -d /service/<servoce_name>`: Stops a service
   - `svstat /service/<servoce_name>`: Check the service status

## Dependencies

The following Linux packages must be installed manually by creating symlinks (see Installation section below):

* `msmtp`
* `lynx`
* `logrotate`

The compiled binaries of the above tools is provided under the `opt` subdirectory. These binaries have been compiled on a Raspberry Pi 3 B+
running Venus OS version 3.55 (`5.10.110-rpi-venus-4`).

On Venus OS versions above 3.67: the following Linux packages must be installed with opkg (see Installation section below):

* `git`
* `zstd`
* `bc`

The following Python modules must be installed manually with `pip3 install <module>`:

* `pyserial`
* `speedtest-cli`

## Installation

1. Clone this repository into `/data/nastia-server` on your Victron Venus OS system.

   ```bash
   git clone --recurse-submodules -b venus-os https://github.com/microfarad-de/nastia-server.git /data/nastia-server
   ```

   For an existing clone, use `git submodule update --init` to download the submodules.

   > **Note:** If `/data/inetbox2mqtt` already exists as a directory, move it away first. The installation script replaces it with a symbolic link to the submodule.

2. Configure the following in the Venus GUI at `http://<rpi_ip_address>`:
   - Enable MQTT access under **Settings > Services**
   - Enable Node-RED under **Settings > Venus OS Large features**

3. Edit the configuration files:
   - `etc/nastia-server.conf`
   - `opt/inetbox2mqtt/etc/inetbox2mqtt`, see the [inetbox2mqtt documentation](https://github.com/microfarad-de/inetbox2mqtt)
   - `etc/sensor-daemon.local` (only required for Tuya devices)

4. Call the installation script:

   ```bash
   /data/nastia-server/install.sh
   ```

   This script will perform the following actions:
   - Create the symbolic link `/data/inetbox2mqtt`
   - Create all of the required symbolic links for the services, tools and configuration files
   - Enable classic Bluetooth, reduce the baud rate of the Bluetooth adapter and disable the `vesmart-server` service, which interferes with RFCOMM communication
   - Enable Node-RED access via plain HTTP, required for avoiding periodic connectivity loss when running the dashboard as a home screen app
   - Add a call to itself to `/data/rcS.local`, which Venus OS executes upon every boot

   A Venus OS firmware update replaces the root file system and thus removes these changes, while the contents of `/data` are preserved. Calling the script upon every boot restores them automatically. It only changes what is missing, so it is safe to run it repeatedly. The output of the last boot is written to `/data/log/nastia-server/install.log`, which is empty if there was nothing to restore.

   > **Note:** Packages installed with `opkg` are not restored and must be installed again manually following a firmware update.

5. On Venus OS versions above 3.67: install required packages:

* `opkg update`
* `opkg install git`
* `opkg install zstd`
* `opkg install bc`

6. Reboot the system.

## Updating

```bash
cd /data/nastia-server
git pull
git submodule update --init
./install.sh
```

Commit changes to a submodule in its own directory first (e.g. `opt/inetbox2mqtt`, on the branch `main`), push them, then commit the new submodule version in this repository.

## Node-RED Dashboard

The Node-RED flow under `node-red` provides a dashboard for controlling the Truma Combi heater and the fridge, and for displaying the energy and environment data.
See [node-red/README.md](node-red/README.md) for the setup instructions and screenshots.
