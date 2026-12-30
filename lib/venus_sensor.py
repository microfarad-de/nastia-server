#
# Victron temperature sensors, shared by sensor-daemon and tuya-daemon
#
# This source file is part of the following repository:
# http://www.github.com/microfarad-de/nastia-server
#
# Please visit:
#   http://www.microfarad.de
#   http://www.github.com/microfarad-de
#
# Copyright (C) 2026 Karim Hraibi (khraibi@gmail.com)
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

import logging
import logging.handlers
import os
import re
import sys
import threading
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.realpath(__file__)), '..'))
sys.path.insert(1, '/opt/victronenergy/dbus-systemcalc-py/ext/velib_python')

CONFIG_FILE = os.path.join(ROOT, 'etc/nastia-server')  # .conf and .local
VICTRON_SETTINGS = '/data/conf/settings.xml'

# Victron temperature types
TEMPERATURE_TYPES = {'battery': 0, 'fridge': 1, 'generic': 2, 'room': 3, 'outdoor': 4, 'water_heater': 5, 'freezer': 6}

STATUS_OK           = 0
STATUS_DISCONNECTED = 1

log = logging.getLogger('venus-sensor')


class ConfigError(Exception):
    pass


# Parse the configuration files, the .local file has priority (see lib/config.sh)
def read_config():
    config = {}
    for ext in ('.conf', '.local'):
        try:
            with open(CONFIG_FILE + ext) as f:
                lines = f.read().splitlines()
        except FileNotFoundError:
            continue
        for line in lines:
            key, sep, value = line.partition('=')
            if sep and not key.strip().startswith('#'):
                config[key.strip()] = value.split('#')[0].strip().strip('"')
    return config


# Return the time zone selected in the Victron GUI, the system itself always uses UTC
def victron_time_zone():
    try:
        with open(VICTRON_SETTINGS, encoding='utf-8') as f:
            match = re.search(r'<TimeZone\b[^>]*>([^<]+)</TimeZone>', f.read())
    except FileNotFoundError:
        match = None
    return match[1].strip().strip('/') if match else ''  # UTC is stored as /UTC


# Log to <name>.log
def setup_logging(config, name):
    log_dir = config.get('LOG_DIR', '/var/log/nastia-server')
    handler = logging.handlers.WatchedFileHandler(os.path.join(log_dir, f'{name}.log'))
    logging.Formatter.converter = time.gmtime
    logging.basicConfig(level=logging.INFO, handlers=[handler],
                        format='%(asctime)s UTC: [%(levelname)s] %(message)s', datefmt='%Y-%m-%d %H:%M:%S')


# Polls a sensor in the background and publishes its values on the D-Bus
# config: name, instance, type, interval, offset, connection and source, an object
#         whose read() returns the temperature and humidity or raises an exception
class Sensor:
    def __init__(self, config, timeout, create_service, call_soon):
        self.name      = config['name']
        self.source    = config['source']
        self.interval  = config['interval']
        self.offset    = config['offset']
        self.timeout   = timeout
        self.call_soon = call_soon      # Executes a function in the main thread
        self.last_read = time.monotonic()
        self.connected = None
        self.service   = create_service(config)

    def start(self):
        threading.Thread(target=self.run, daemon=True).start()

    def run(self):
        while True:
            self.poll()
            time.sleep(self.interval)

    def poll(self):
        try:
            temperature, humidity = self.source.read()
            values, error = (round(temperature + self.offset, 2), humidity), None
        except Exception as e:
            values, error = None, e
        self.call_soon(self.update, values, error)

    # Keep the last values during short interruptions
    def update(self, values, error):
        if values is not None:
            self.last_read = time.monotonic()
            if self.connected is not True:
                log.info(f"{self.name} connected: {values[0]}°C" + (f", {values[1]}%" if values[1] is not None else ""))
            self.connected = True
            self.publish(values[0], values[1], STATUS_OK)
        elif self.connected is not False and time.monotonic() - self.last_read >= self.timeout:
            log.warning(f"{self.name} disconnected: {error}")
            self.connected = False
            self.publish(None, None, STATUS_DISCONNECTED)
        return False

    def publish(self, temperature, humidity, status):
        with self.service as s:
            s['/Temperature'] = temperature
            s['/Humidity']    = humidity
            s['/Status']      = status
            s['/Connected']   = 1 if status == STATUS_OK else 0


# Create a Victron temperature sensor
def create_service(config):
    import dbus
    from vedbus import VeDbusService
    name = f"com.victronenergy.temperature.{re.sub(r'[^a-z0-9]', '_', config['name'].lower())}"
    # Each service requires its own D-Bus connection
    service = VeDbusService(name, dbus.SystemBus(private=True), register=False)
    service.add_path('/Mgmt/ProcessName', os.path.realpath(sys.argv[0]))
    service.add_path('/Mgmt/ProcessVersion', '1.0')
    service.add_path('/Mgmt/Connection', config['connection'])
    service.add_path('/DeviceInstance', config['instance'])
    service.add_path('/ProductId', 0)
    service.add_path('/ProductName', 'Temperature sensor')
    service.add_path('/CustomName', config['name'])
    service.add_path('/Connected', 0)
    service.add_path('/Status', STATUS_DISCONNECTED)
    service.add_path('/TemperatureType', config['type'])
    service.add_path('/Temperature', None)
    service.add_path('/Humidity', None)
    service.register()
    return service


# Publish the sensors, only returns upon failure
def run_sensors(sensors, timeout):
    from dbus.mainloop.glib import DBusGMainLoop
    from gi.repository import GLib
    DBusGMainLoop(set_as_default=True)

    for sensor in sensors:
        Sensor(sensor, timeout, create_service, GLib.idle_add).start()
    GLib.MainLoop().run()
