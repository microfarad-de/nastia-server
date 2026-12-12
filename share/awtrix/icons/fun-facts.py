#!/usr/bin/env python3
#
# Generate the 8x8 AWTRIX NG icon for bin/fun-facts: a light bulb
#
# Writes fun-facts.gif next to this script. With a path as argument, it also
# writes an enlarged preview on black (like the display) to that path.
# Requires Pillow.
#
# bin/fun-facts uploads fun-facts.gif to the clock when it is missing there.
# After a change to the icon, upload it by hand (same name overwrites):
#   curl -s -F file=@fun-facts.gif http://ulanzi.fritz.box/api/v1/files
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

import pathlib
import sys

from PIL import Image


PALETTE = {
    "Y": (255, 214, 40),   # glass, bright yellow
    "y": (225, 150, 0),    # glass outline, amber
    "h": (255, 250, 200),  # highlight
    "g": (180, 180, 190),  # base, light grey
    "d": (110, 110, 120),  # base thread, dark grey
}

# "." is transparent. Variant "D" of 2026-12-12: 6 px wide glass, base with tip
ART = [
    "..yyyy..",
    ".yhYYYy.",
    ".yhYYYy.",
    ".yYYYYy.",
    "..yYYy..",
    "..gggg..",
    "..dddd..",
    "...gg...",
]


def main():
    here = pathlib.Path(__file__).resolve().parent

    img = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    for y, row in enumerate(ART):
        for x, c in enumerate(row):
            if c != ".":
                img.putpixel((x, y), PALETTE[c] + (255,))

    img.save(here / "fun-facts.gif", transparency=0)

    if len(sys.argv) > 1:
        preview = Image.new("RGBA", (8, 8), (0, 0, 0, 255))
        preview.alpha_composite(img)
        preview.resize((256, 256), Image.NEAREST).save(sys.argv[1])


if __name__ == "__main__":
    main()
