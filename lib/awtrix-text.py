#!/usr/bin/env python3
#
# Clean up text for the AWTRIX NG display
#
# Reads text from stdin and prints it as a single line that contains only
# characters the clock's fonts can draw. Typographic punctuation is replaced
# by its ASCII equivalent; any other unsupported character (emoji, symbols,
# other scripts) is dropped, because the clock would draw it as "?".
#
# The firmware docs (docs/reference/visuals.md, "What is mapped") list more
# characters than are actually drawn: on AWTRIX NG 1.3.0 the quotes „ “ ”
# (the docs list “ ”) are drawn as "?". So only a conservative set is kept:
# ASCII, Latin-1 (ä ö ü ß é à ...), Latin Extended-A, "€" and "ẞ".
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

import re
import sys
import unicodedata


# Typographic characters and their ASCII replacements
REPLACE = {
    "„": '"',    # „ double low-9 quotation mark (German opening quote)
    "“": '"',    # “ left double quotation mark
    "”": '"',    # ” right double quotation mark
    "‟": '"',    # ‟ double high-reversed-9 quotation mark
    "«": '"',    # « left-pointing double angle quotation mark
    "»": '"',    # » right-pointing double angle quotation mark
    "‚": "'",    # ‚ single low-9 quotation mark
    "‘": "'",    # ‘ left single quotation mark
    "’": "'",    # ’ right single quotation mark (also the apostrophe)
    "‛": "'",    # ‛ single high-reversed-9 quotation mark
    "‹": "'",    # ‹ single left-pointing angle quotation mark
    "›": "'",    # › single right-pointing angle quotation mark
    "´": "'",    # ´ acute accent used as an apostrophe
    "‐": "-",    # ‐ hyphen
    "‑": "-",    # ‑ non-breaking hyphen
    "‒": "-",    # ‒ figure dash
    "–": "-",    # – en dash
    "—": "-",    # — em dash
    "−": "-",    # − minus sign
    "…": "...",  # … horizontal ellipsis
    "­": "",     # soft hyphen
    "​": "",     # zero-width space
    "×": "x",    # × multiplication sign
}


# Characters the clock draws
def isDisplayable(c):
    code = ord(c)
    return (0x20 <= code <= 0x7e        # ASCII
            or 0xa1 <= code <= 0xff     # Latin-1 supplement
            or 0x100 <= code <= 0x17f   # Latin Extended-A
            or c in "€ẞ")


def clean(text):
    # Compose accents that come as separate combining characters (a + ̈ -> ä)
    text = unicodedata.normalize("NFC", text)

    text = "".join(REPLACE.get(c, c) for c in text)

    # All kinds of whitespace (line breaks, tabs, special spaces) -> one space
    text = re.sub(r"\s+", " ", text)

    text = "".join(c for c in text if isDisplayable(c))

    # Squeeze the spaces left by dropped characters
    return re.sub(r" +", " ", text).strip()


if __name__ == "__main__":
    print(clean(sys.stdin.read()))
