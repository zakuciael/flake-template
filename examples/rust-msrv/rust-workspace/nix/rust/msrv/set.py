"""Set a shared MSRV without losing manifest comments."""

import json
import re
import subprocess
import sys
from pathlib import Path

import tomlkit

version = sys.argv[1]
if not re.fullmatch(r"1\.[1-9][0-9]*(?:\.(?:0|[1-9][0-9]*))?", version):
    sys.exit("Specify a Rust release such as 1.85 or 1.85.1.")
if int(version.split(".")[1]) < 85:
    sys.exit("Edition 2024 requires Rust 1.85 or later.")

metadata = json.loads(subprocess.check_output([
    "cargo", "metadata", "--format-version", "1", "--no-deps", "--locked",
]))
root = Path(metadata["workspace_root"])
manifest = root / "Cargo.toml"
doc = tomlkit.parse(manifest.read_text())
updates = {manifest: doc}
if "workspace" in doc:
    doc["workspace"].setdefault("package", {})["rust-version"] = version
    for package in metadata["packages"]:
        path = Path(package["manifest_path"])
        if not path.is_relative_to(root):
            sys.exit(f"Refusing to edit a manifest outside {root}: {path}")
        if path not in updates:
            updates[path] = tomlkit.parse(path.read_text())
        member = updates[path]["package"]
        if member.get("rust-version") != {"workspace": True}:
            member.pop("rust-version", None)
            member[tomlkit.key(["rust-version", "workspace"])] = True
else:
    doc["package"]["rust-version"] = version

for path, document in updates.items():
    path.write_text(tomlkit.dumps(document))
