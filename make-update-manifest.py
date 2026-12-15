#!/usr/bin/env python3
"""Generate publisher metadata only after a real nonempty installer exists."""
import json
import plistlib
import re
import sys
from pathlib import Path


def make_manifest(dmg, info, notes):
    version = plistlib.loads(info.read_bytes())["CFBundleShortVersionString"]
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version):
        raise ValueError("Invalid release version")
    if not re.fullmatch(r"LogoGlow-" + re.escape(version) + r"-[A-Za-z0-9_]+\.dmg", dmg.name):
        raise ValueError("Installer filename must match the bundle version")
    if not dmg.is_file() or dmg.stat().st_size <= 0:
        raise ValueError("A nonempty DMG is required")
    return dict(schema=1, tag="v" + version, prerelease=False, dmg=dmg.name,
                size=dmg.stat().st_size, notes=notes.read_text(encoding="utf-8")[:12000])


if __name__ == "__main__":
    root = Path(__file__).resolve().parent
    dmg = Path(sys.argv[1])
    manifest = make_manifest(dmg, root / "Info.plist", root / "release-notes.md")
    output = dmg.parent / "LogoGlow-update.json"
    output.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Created {output}; attach it with the DMG to the latest stable release.")
