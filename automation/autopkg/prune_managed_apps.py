#!/usr/bin/env python3
"""Retain recent AutoPkg app versions without deleting unrelated repo assets."""

from __future__ import annotations

import argparse
import plistlib
import re
import shutil
from collections import Counter, defaultdict
from pathlib import Path


TARGETS = {"Chrome", "Slack", "Zoom", "Install Google Earth Pro ", "MicrosoftTeams"}


def version_key(value: str):
    return tuple(int(part) if part.isdigit() else part.lower() for part in re.split(r"(\d+)", value))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("repo", type=Path)
    parser.add_argument("--keep", type=int, default=3)
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--archive", type=Path)
    args = parser.parse_args()
    if args.apply and not args.archive:
        parser.error("--apply requires --archive so removed items remain recoverable")

    entries = []
    references: Counter[str] = Counter()
    for path in (args.repo / "pkgsinfo").rglob("*"):
        if path.name.startswith(".") or not path.is_file():
            continue
        try:
            with path.open("rb") as handle:
                item = plistlib.load(handle)
        except Exception:
            continue
        location = item.get("installer_item_location")
        if location:
            references[location] += 1
        if item.get("name") not in TARGETS:
            continue
        variant = (
            item.get("name"),
            tuple(sorted(item.get("catalogs", []))),
            item.get("minimum_os_version", ""),
            tuple(sorted(item.get("supported_architectures", []))),
        )
        entries.append((variant, item.get("version", "0"), path, location))

    groups = defaultdict(list)
    for entry in entries:
        groups[entry[0]].append(entry)

    candidates = []
    for group in groups.values():
        group.sort(key=lambda entry: version_key(entry[1]), reverse=True)
        candidates.extend(group[args.keep :])

    if not candidates:
        print("No managed app versions are eligible for pruning.")
        return 0

    for variant, version, path, location in sorted(candidates, key=lambda entry: str(entry[2])):
        print(f"PRUNE {variant[0]} {version}: {path.relative_to(args.repo)}")
        if location and references[location] == 1:
            print(f"      installer: pkgs/{location}")

    if not args.apply:
        print(f"Dry run: {len(candidates)} pkginfo item(s). Re-run with --apply and --archive.")
        return 0

    for _, _, path, location in candidates:
        pkginfo_target = args.archive / path.relative_to(args.repo)
        pkginfo_target.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(str(path), str(pkginfo_target))
        if location and references[location] == 1:
            package = args.repo / "pkgs" / location
            if package.exists():
                package_target = args.archive / "pkgs" / location
                package_target.parent.mkdir(parents=True, exist_ok=True)
                shutil.move(str(package), str(package_target))

    print(f"Archived {len(candidates)} old pkginfo item(s) under {args.archive}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
