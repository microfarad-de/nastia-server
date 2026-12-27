#!/bin/bash

# KHr
# Apply all the changes required for running nastia-server and its submodules, e.g.
# inetbox2mqtt, to a fresh Venus OS installation
#
# This script only changes what is missing, thus it is safe to run it repeatedly.
# It is called from /data/rcS.local upon every boot in order to restore the changes
# following a Venus OS firmware update, which replaces the root file system.

VICTRON_DIR="/opt/victronenergy"
SERVICE_DIR="$VICTRON_DIR/service"
INSTALL_SCRIPT="/data/nastia-server/install.sh"
INSTALL_LOG="/data/log/nastia-server/install.log"
BOOT_SCRIPT="/data/rcS.local"

# Packages required by nastia-server, which are not part of Venus OS
PACKAGES="git zstd bc"
PACKAGES_LOG="/data/log/nastia-server/packages.log"
PACKAGES_LOCK="/run/nastia-server-packages.lock"
PACKAGES_URL="https://updates.victronenergy.com/feeds/venus/"

# Web page of the GUI v2 and the script to be added to it
GUI_PAGE="/var/www/venus/gui-v2/index.html"
GUI_PATCH="/data/nastia-server/etc/gui-v2-keyboard.html"

# Former location of this script, replaced in $BOOT_SCRIPT
OLD_INSTALL_SCRIPT="/data/inetbox2mqtt/install.sh"
OLD_INSTALL_LOG="/data/log/inetbox2mqtt-install.log"


# Create or correct a symbolic link, return 0 only if something has been changed
# $1: target, $2: link name
function link {
  local target="$1"
  local name="$2"

  if [[ ! -e "$target" ]]; then
    echo "[WARNING] $target not found, skipping $name"
    return 1
  fi
  [[ "$(readlink "$name")" == "$target" ]] && return 1
  ln -sfn "$target" "$name" || return 1
  echo "Linked $name -> $target"
}

# Link all the services found within a directory
# /service is a copy of $SERVICE_DIR created during early boot, before /data/rcS.local
# is called. Link to both, such that the services start without an additional reboot.
# $1: directory containing the services
function linkServices {
  local service
  for service in "$1"/*; do
    link "$service" "$SERVICE_DIR/$(basename "$service")"
    link "$service" "/service/$(basename "$service")"
  done
}

# Remove the links to services which no longer exist, e.g. after renaming a service
function removeObsoleteServices {
  local name
  for name in "$SERVICE_DIR"/* /service/*; do
    if [[ -L "$name" && ! -e "$name" && "$(readlink "$name")" == /data/*/service/* ]]; then
      rm -f "$name" && echo "Removed obsolete link $name"
    fi
  done
}

# Link the inetbox2mqtt submodule to the directory it expects to be located in
function linkInetbox {
  local target="/data/nastia-server/opt/inetbox2mqtt"
  local name="/data/inetbox2mqtt"

  if [[ -d "$name" && ! -L "$name" ]]; then
    # Never replace an existing directory, it might contain local changes
    echo "[WARNING] $name is a directory, using it instead of the submodule $target"
  elif [[ ! -e "$target/src/main.py" ]]; then
    echo "[WARNING] $target is empty, call: git submodule update --init"
  else
    link "$target" "$name"
  fi
}

# Call this script from /data/rcS.local upon every boot
# The call is inserted at the top in order to complete before any other commands,
# e.g. SetupHelper, start modifying the root file system.
function addBootHook {
  local first=""

  if grep -qsF "$OLD_INSTALL_SCRIPT" "$BOOT_SCRIPT"; then
    sed "s|$OLD_INSTALL_SCRIPT|$INSTALL_SCRIPT|g;s|$OLD_INSTALL_LOG|$INSTALL_LOG|g" "$BOOT_SCRIPT" > "$BOOT_SCRIPT.tmp" \
      && mv "$BOOT_SCRIPT.tmp" "$BOOT_SCRIPT" || return 1
    echo "Replaced $OLD_INSTALL_SCRIPT in $BOOT_SCRIPT"
  fi

  if ! grep -qsF "$INSTALL_SCRIPT" "$BOOT_SCRIPT"; then
    [[ -f "$BOOT_SCRIPT" ]] && IFS= read -r first < "$BOOT_SCRIPT"
    {
      if [[ "$first" == "#!"* ]]; then echo "$first"; else echo "#!/bin/bash"; fi
      echo
      echo "# Restore the nastia-server system changes (e.g. after a firmware update)"
      echo "if [ -x $INSTALL_SCRIPT ]; then"
      echo "	$INSTALL_SCRIPT > $INSTALL_LOG 2>&1"
      echo "fi"
      if [[ "$first" == "#!"* ]]; then
        tail -n +2 "$BOOT_SCRIPT"
      elif [[ -f "$BOOT_SCRIPT" ]]; then
        cat "$BOOT_SCRIPT"
      fi
    } > "$BOOT_SCRIPT.tmp" && mv "$BOOT_SCRIPT.tmp" "$BOOT_SCRIPT" || return 1
    echo "Added $INSTALL_SCRIPT to $BOOT_SCRIPT"
  fi
  [[ -x "$BOOT_SCRIPT" ]] || chmod 755 "$BOOT_SCRIPT"
}


# Insert our script into the web page of the GUI v2, replace a previous version of it
# The page is only changed if it looks as expected, i.e. it still handles the virtual keyboard
function patchGui {
  local original="$GUI_PAGE.original"
  local patched="$GUI_PAGE.patched"
  local result=1

  # Remove the previous version of the script
  sed '/<!-- nastia-server keyboard begin -->/,/<!-- nastia-server keyboard end -->/d' "$GUI_PAGE" > "$original"

  if [[ ! -s "$GUI_PATCH" ]]; then
    echo "[WARNING] $GUI_PATCH not found, skipping $GUI_PAGE"
  elif ! grep -q 'data-qinputcontext' "$original" || [[ "$(grep -c '^[[:space:]]*</body>' "$original")" != 1 ]]; then
    echo "[WARNING] $GUI_PAGE has an unknown format, not adding $GUI_PATCH"
  else
    # Insert the script in front of the closing tag
    awk -v patch="$GUI_PATCH" '
      /^[[:space:]]*<\/body>/ { while ((getline line < patch) > 0) print line }
      { print }' "$original" > "$patched"
    if ! cmp -s "$patched" "$GUI_PAGE"; then
      chmod 644 "$patched" && mv "$patched" "$GUI_PAGE" && echo "Added $GUI_PATCH to $GUI_PAGE" && result=0
    fi
  fi
  rm -f "$original" "$patched"
  return $result
}

# Print the packages which are not installed
function missingPackages {
  local package
  for package in $PACKAGES; do
    command -v "$package" > /dev/null || echo -n " $package"
  done
}

# Install the missing packages, wait for up to one hour for the internet connection
function installPackages {
  local i failed=0

  # Exit if another instance is already running
  exec 9> "$PACKAGES_LOCK"
  flock -n 9 || return 1
  exec > "$PACKAGES_LOG" 2>&1

  echo "$(date): Missing packages:$(missingPackages)"
  for (( i = 0; i < 60; i++ )); do
    if curl -s -m 20 -o /dev/null "$PACKAGES_URL"; then
      opkg update && opkg install $(missingPackages)
      if [[ -z "$(missingPackages)" ]]; then
        echo "$(date): All packages have been installed"
        return 0
      fi
      (( ++failed >= 3 )) && break
    fi
    sleep 60
  done
  echo "$(date): [ERROR] Failed to install:$(missingPackages), trying again upon the next boot"
  return 1
}


# Restore the changes automatically following a firmware update
mkdir -p "$(dirname "$INSTALL_LOG")"
addBootHook

# The root file system is mounted read-only following a firmware update
"$VICTRON_DIR/swupdate-scripts/remount-rw.sh"

# Enable classic Bluetooth
BLE_CONF="/etc/bluetooth/ble.conf"
if grep -q '^[[:space:]]*ControllerMode[[:space:]]*=[[:space:]]*le[[:space:]]*$' "$BLE_CONF"; then
  sed -i 's|^[[:space:]]*ControllerMode[[:space:]]*=[[:space:]]*le[[:space:]]*$|ControllerMode = dual|' "$BLE_CONF"
  echo "Enabled classic Bluetooth in $BLE_CONF"
fi

# Attach the onboard Bluetooth chip at 460800 baud, as done by Raspberry Pi OS (/usr/bin/btuart)
# The default of 921600 baud is too fast for the mini UART (ttyS0) without flow control,
# which causes data loss and sporadic failures to detect the Bluetooth adapter upon boot.
MACHINE_RULES="/etc/udev/rules.d/machine.rules"
if grep -q '/dev/ttyS0 bcm43xx 921600 ' "$MACHINE_RULES"; then
  sed -i 's|/dev/ttyS0 bcm43xx 921600 |/dev/ttyS0 bcm43xx 460800 |' "$MACHINE_RULES"
  echo "Reduced Bluetooth baud rate in $MACHINE_RULES"
fi

# Disable SSH password login, but only if a key has been installed for logging in
SSHD_CONF="/etc/ssh/sshd_config"
SSH_KEYS="/data/home/root/.ssh/authorized_keys"
if grep -qE '^#?PasswordAuthentication[[:space:]]+yes' "$SSHD_CONF"; then
  if grep -qsE '^[^#]*(ssh-|ecdsa-|sk-)' "$SSH_KEYS"; then
    sed -i -E 's/^#?PasswordAuthentication[[:space:]]+yes.*/PasswordAuthentication no/' "$SSHD_CONF"
    echo "Disabled SSH password login in $SSHD_CONF"
  else
    echo "[WARNING] No SSH key found in $SSH_KEYS, password login remains enabled"
  fi
fi

# Disable redundant time stamp in Node-RED log
for file in "$SERVICE_DIR/node-red-venus/log/run" "/service/node-red-venus/log/run"; do
  if grep -q 'multilog t ' "$file"; then
    sed -i 's/multilog t /multilog /' "$file"
    echo "Disabled time stamp in $file"
  fi
done

# Disable the vesmart-server service
VESMART_DOWN="$VICTRON_DIR/service-templates/vesmart-server/down"
if [[ ! -e "$VESMART_DOWN" ]]; then
  touch "$VESMART_DOWN" && echo "Disabled vesmart-server"
fi

removeObsoleteServices

# Create symbolic links for inetbox2mqtt components
linkInetbox
linkServices /data/inetbox2mqtt/service
link /data/inetbox2mqtt/etc/inetbox2mqtt /etc/inetbox2mqtt
link /data/nastia-server/node-red/settings-user.js /data/home/nodered/.node-red/settings-user.js
if link /data/inetbox2mqtt/etc/udev/rules.d/zz-serial-starter-override.rules /etc/udev/rules.d/zz-serial-starter-override.rules; then
  # USB devices have been detected before the rule was in place, thus apply it now
  udevadm control --reload
  udevadm trigger --action=add --subsystem-match=tty --property-match=ID_MODEL=FT232R_USB_UART
  udevadm settle --timeout=10
fi

# Prevent Venus OS from probing unknown serial devices, e.g. the LIN bus adapter
# This link is not removed by a firmware update, thus it protects the LIN bus in case
# the above udev rule is missing. It takes effect upon the next reboot.
mkdir -p /data/conf/serial-starter.d
link /data/inetbox2mqtt/etc/serial-starter.d/ignore-unknown.conf /data/conf/serial-starter.d/ignore-unknown.conf

# Create symbolic links for nastia-server components
linkServices /data/nastia-server/service
mkdir -p /usr/local/etc
link /data/nastia-server/opt/logrotate-3.21.0/logrotate /usr/sbin/logrotate
link /data/nastia-server/opt/msmtp-1.8.24/src/msmtp /usr/bin/msmtp
link /data/nastia-server/opt/lynx2.9.0/lynx /usr/bin/lynx
link /data/nastia-server/opt/lynx2.9.0/lynx.cfg /usr/local/etc/lynx.cfg
link /data/nastia-server/etc/nastia-server.conf /etc/nastia-server.conf
link /data/nastia-server/etc/cron.d/nastia-server /etc/cron.d/nastia-server
link /data/nastia-server/etc/logrotate.conf /etc/logrotate.conf

# Don't open the virtual keyboard when tapping a small number in the GUI v2, e.g. the heater temperature
patchGui

# Install missing packages in the background, as there is no internet connection yet
# during boot and the installation takes several minutes
if [[ -n "$(missingPackages)" ]]; then
  echo "Installing missing packages in the background:$(missingPackages), see $PACKAGES_LOG"
  ( trap '' HUP; installPackages ) > /dev/null 2>&1 < /dev/null &
fi

exit 0
