#!/usr/bin/env python3
"""Validate staged Munki metadata before it is published."""

from __future__ import annotations

import argparse
import plistlib
import sys
from pathlib import Path


def load_plist(path: Path):
    with path.open("rb") as handle:
        return plistlib.load(handle)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("staging", type=Path)
    parser.add_argument("repo", type=Path)
    args = parser.parse_args()

    errors: list[str] = []
    catalog_items: dict[str, set[str]] = {}
    item_count = 0

    for path in sorted((args.staging / "catalogs").iterdir()):
        if path.name.startswith(".") or not path.is_file():
            continue
        try:
            catalog = load_plist(path)
        except Exception as err:
            errors.append(f"Invalid catalog {path.name}: {err}")
            continue
        if not isinstance(catalog, list):
            errors.append(f"Catalog {path.name} is not an array")
            continue
        names: set[str] = set()
        for item in catalog:
            if not isinstance(item, dict) or not item.get("name"):
                errors.append(f"Catalog {path.name} contains an unnamed item")
                continue
            names.add(item["name"])
            item_count += 1
            location = item.get("installer_item_location")
            if location:
                package = args.repo / "pkgs" / location
                if not package.is_file():
                    errors.append(f"Missing installer item: {location}")
                else:
                    try:
                        with package.open("rb") as handle:
                            handle.read(1)
                    except OSError as err:
                        errors.append(f"Unreadable installer item {location}: {err}")
            icon = item.get("icon_name")
            if icon and not (args.repo / "icons" / icon).is_file():
                errors.append(f"Missing icon: {icon}")
        catalog_items[path.name] = names

    manifest_count = 0
    for path in sorted((args.repo / "manifests").iterdir()):
        if path.name.startswith(".") or not path.is_file():
            continue
        try:
            manifest = load_plist(path)
        except Exception as err:
            errors.append(f"Invalid manifest {path.name}: {err}")
            continue
        manifest_count += 1
        available: set[str] = set()
        for catalog_name in manifest.get("catalogs", []):
            logical_name = catalog_name
            if catalog_name.startswith("production-"):
                logical_name = "production"
            elif catalog_name.startswith("testing-"):
                logical_name = "testing"
            if logical_name not in catalog_items:
                errors.append(f"Manifest {path.name} references missing catalog {catalog_name}")
            available.update(catalog_items.get(logical_name, set()))
        for section in ("managed_installs", "optional_installs", "managed_uninstalls"):
            for name in manifest.get(section, []):
                if name not in available:
                    errors.append(
                        f"Manifest {path.name} {section} references missing item {name}"
                    )

    if errors:
        for error in errors:
            print(f"ERROR: {error}", file=sys.stderr)
        print(f"Validation failed with {len(errors)} error(s).", file=sys.stderr)
        return 1

    print(
        f"Validated {len(catalog_items)} catalogs, {item_count} catalog entries, "
        f"and {manifest_count} manifests."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
