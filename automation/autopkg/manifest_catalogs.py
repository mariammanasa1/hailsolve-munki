#!/usr/bin/env python3
"""Print the unique catalog names referenced by Munki manifests."""

from __future__ import annotations

import plistlib
import sys
from pathlib import Path


names: set[str] = set()
for argument in sys.argv[1:]:
    with Path(argument).open("rb") as handle:
        names.update(plistlib.load(handle).get("catalogs", []))
for name in sorted(names):
    print(name)
