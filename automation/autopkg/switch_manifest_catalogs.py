#!/usr/bin/env python3
"""Switch Munki manifests to already-verified blue/green catalog names."""

from __future__ import annotations

import argparse
import plistlib
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("manifests", type=Path)
    parser.add_argument("--production", required=True)
    parser.add_argument("--testing", required=True)
    args = parser.parse_args()

    for path in sorted(args.manifests.iterdir()):
        if path.name.startswith(".") or not path.is_file():
            continue
        with path.open("rb") as handle:
            manifest = plistlib.load(handle)
        updated = []
        for catalog in manifest.get("catalogs", []):
            if catalog == "production" or catalog.startswith("production-"):
                updated.append(args.production)
            elif catalog == "testing" or catalog.startswith("testing-"):
                updated.append(args.testing)
            else:
                updated.append(catalog)
        manifest["catalogs"] = updated
        payload = plistlib.dumps(manifest, fmt=plistlib.FMT_XML, sort_keys=False)
        # Write through the existing remote inode; replacing files on this SFTP
        # mount causes Apache access failures until server-side metadata catches up.
        with path.open("wb") as handle:
            handle.write(payload)
        print(f"Switched {path.name}: {', '.join(updated)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
