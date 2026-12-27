"""Compose in a disposable Git repository before changing the destination."""

import argparse
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

STORE = Path(os.environ["PARTS_STORE"])
BUILDER = ["flake-parts-builder", "add", "--disable-base", "-I", STORE]


def run(*args, cwd):
    subprocess.run(args, cwd=cwd, check=True)


def initialize(project, target, parts):
    project.mkdir()
    # The upstream init command supplies a different flake and bootstrap.
    subprocess.run(
        [*BUILDER, "-p", parts, project], check=True, stdout=subprocess.DEVNULL
    )
    (project / "flake.nix").write_bytes(Path(os.environ["FLAKE_ENTRY"]).read_bytes())
    if (target / "assets/icon.svg").exists():
        (project / "assets/icon.svg").unlink()

    readme = target / "README.md"
    starter = (
        f'<img src="assets/icon.svg" width="64" height="64" alt="">\n\n'
        f"# {target.name}\n\nCreated in [T3 Code](https://t3.codes).\n"
    )
    if readme.exists() and readme.read_text() != starter:
        (project / "README.md").unlink()


def install(project, target):
    files = [
        p.relative_to(project)
        for p in project.rglob("*")
        if p.is_file() and ".git" not in p.relative_to(project).parts
    ]
    for path in files:
        dest = target / path
        if any(
            p.is_symlink() or (p.exists() and not p.is_dir())
            for p in dest.parents
            if p.is_relative_to(target)
        ):
            sys.exit(f"Unsafe destination for {dest}")
        if dest.is_symlink() or (dest.exists() and path.name != "README.md"):
            sys.exit(f"File already exists: {dest}")
    target.mkdir(parents=True, exist_ok=True)
    if not (target / ".git").exists():
        run("git", "init", "-q", cwd=target)
    for path in files:
        dest = target / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes((project / path).read_bytes())
    # Make new files visible to flakes without staging their contents.
    run("git", "add", "-N", "--", *files, cwd=target)


def main():
    parser = argparse.ArgumentParser(prog="flake-template")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list")
    init = commands.add_parser("init")
    init.add_argument("directory", type=Path)
    init.add_argument("-p", "--parts", default="default")
    args = parser.parse_args()
    available = {p.name for p in (STORE / "flake-parts").iterdir()}
    if args.command == "list":
        print(*sorted(available), sep="\n")
        return
    target = args.directory.resolve()
    if not re.fullmatch("[a-zA-Z0-9][a-zA-Z0-9_.-]*", target.name):
        parser.error(
            "Use a project name with letters, digits, periods, underscores or hyphens."
        )
    selected = set(args.parts.split(",")) | {"default"}
    if unknown := selected - available:
        parser.error(f"Unknown parts: {', '.join(sorted(unknown))}")
    with tempfile.TemporaryDirectory() as tmp:
        project = Path(tmp) / target.name
        initialize(project, target, ",".join(sorted(selected)))
        run("git", "init", "-q", cwd=project)
        run("git", "add", ".", cwd=project)
        run("nix", "run", ".#write-lock", cwd=project)
        run("nix", "run", ".#write-files", cwd=project)
        install(project, target)


if __name__ == "__main__":
    # Child Nix commands do not inherit the flake's nixConfig.
    os.environ["NIX_CONFIG"] = (
        os.environ.get("NIX_CONFIG", "") + "\nextra-experimental-features = pipe-operators"
    )
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
