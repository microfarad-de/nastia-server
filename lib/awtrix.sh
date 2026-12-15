#!/bin/bash
#
# Ulanzi / AWTRIX NG HTTP API functions
#
# This source file is part of the follwoing repository:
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


# Send an HTTP request to AWTRIX
function _awtrixRequest {
  local method="$1"
  local path="$2"

  shift 2

  curl --fail-with-body --silent --show-error \
    --connect-timeout "$CFG_AWTRIX_HTTP_CONNECT_TIMEOUT" \
    --max-time "$CFG_AWTRIX_HTTP_TIMEOUT" \
    -X "$method" \
    -H "Content-Type: application/json" \
    "$@" \
    "${CFG_AWTRIX_HTTP_URL%/}/api/v1/$path"
}


# Create or update a pushed app
function awtrixPushApp {
  local name="$1"
  local payload="$2"

  _awtrixRequest PUT "apps/pushed/$name" --data-raw "$payload"
}


# Delete an app
function awtrixDeleteApp {
  local name="$1"

  _awtrixRequest DELETE "apps/$name"
}


# List all apps
function awtrixListApps {
  _awtrixRequest GET "apps"
}


# Switch an app on or off (true|false); a switched-off app is listed in the
# web UI under "Switched off" and keeps its data
function awtrixSetAppEnabled {
  local name="$1"
  local enabled="$2"

  _awtrixRequest PUT "apps/$name/enabled" --data-raw "$enabled"
}


# Switch to the next app
function awtrixNextApp {
  _awtrixRequest POST "apps/next"
}


# Switch to the previous app
function awtrixPreviousApp {
  _awtrixRequest POST "apps/previous"
}


# Switch to a specific app
function awtrixSwitchApp {
  local name="$1"

  _awtrixRequest PUT "apps/active" --data-raw "$(jq -cn --arg name "$name" '{name: $name}')"
}


# Display a notification
function awtrixNotify {
  local payload="$1"

  _awtrixRequest POST "notifications" --data-raw "$payload"
}


# Dismiss the active notification
function awtrixDismissNotification {
  _awtrixRequest DELETE "notifications/active"
}


# List the files in a folder on the clock (default /ICONS)
function awtrixListFiles {
  local dir="${1:-/ICONS}"

  _awtrixRequest GET "files" -G --data-urlencode "dir=$dir"
}


# Upload an icon (GIF or JPEG) into /ICONS; a file with the same name is overwritten
# Not via _awtrixRequest: a multipart upload must not get the JSON content type
function awtrixUploadIcon {
  local file="$1"

  curl --fail-with-body --silent --show-error \
    --connect-timeout "$CFG_AWTRIX_HTTP_CONNECT_TIMEOUT" \
    --max-time "$CFG_AWTRIX_HTTP_TIMEOUT" \
    -F "file=@$file" \
    "${CFG_AWTRIX_HTTP_URL%/}/api/v1/files"
}


# Retrieve device information and statistics
function awtrixGetDevice {
  _awtrixRequest GET "device"
}


# Retrieve device settings
function awtrixGetSettings {
  _awtrixRequest GET "settings"
}


# Update device settings
function awtrixSetSettings {
  local payload="$1"

  _awtrixRequest PATCH "settings" --data-raw "$payload"
}


# Retrieve system (hardware, network, time zone) settings
function awtrixGetSystem {
  _awtrixRequest GET "system"
}


# Update system settings (only the given fields change)
function awtrixSetSystem {
  local payload="$1"

  _awtrixRequest PUT "system" --data-raw "$payload"
}


# Retrieve display settings
function awtrixGetDisplay {
  _awtrixRequest GET "display"
}


# Update display settings
function awtrixSetDisplay {
  local payload="$1"

  _awtrixRequest PATCH "display" --data-raw "$payload"
}


# Set an indicator
function awtrixSetIndicator {
  local id="$1"
  local payload="$2"

  _awtrixRequest PUT "indicators/$id" --data-raw "$payload"
}


# Clear an indicator
function awtrixClearIndicator {
  local id="$1"

  _awtrixRequest DELETE "indicators/$id"
}

