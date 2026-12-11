#!/usr/bin/env python3
#
# Retrieve stock market data and generate AWTRIX NG app payload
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

import sys
import json
import math
import yfinance as yf


# Retrieve stock market data
def getStock(symbol):
    history = yf.Ticker(symbol).history(
        period="5d",
        interval="1d",
        auto_adjust=False,
        prepost=False,
        timeout=15
    )

    closes = history["Close"].dropna()

    if len(closes) < 2:
        raise ValueError("Insufficient stock price history")

    price = float(closes.iloc[-1])
    previous = float(closes.iloc[-2])

    if not math.isfinite(price) or not math.isfinite(previous):
        raise ValueError("Invalid stock price")

    if previous <= 0:
        raise ValueError("Invalid previous closing price")

    change = round((price / previous - 1) * 100, 2)

    return price, change


# Main routine
def main():
    symbol = sys.argv[1]
    name = sys.argv[2]
    repeat = int(sys.argv[3])
    duration = int(sys.argv[4])
    lifetime = int(sys.argv[5])
    colorUp = "#" + sys.argv[6]
    colorDown = "#" + sys.argv[7]
    colorText = "#" + sys.argv[8]

    price, change = getStock(symbol)

    # Select display color
    if change > 0:
        color = colorUp
    elif change < 0:
        color = colorDown
    else:
        color = colorText

    # Generate AWTRIX NG app payload
    payload = {
        "text": [
            {
                "text": f"{name} {price:.2f} ",
                "color": colorText
            },
            {
                "text": f"{change:+.2f}%",
                "color": color
            }
        ],
        "repeat": repeat,
        "durationMs": duration,
        "lifetimeMs": lifetime,
        "lifetimeExpiry": "mark"
    }

    print(json.dumps(payload, separators=(",", ":")))




#################
####  START  ####
#################

if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        print(str(e), file=sys.stderr)
        sys.exit(1)
