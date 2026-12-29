"""Compose in a disposable Git repository before changing the destination."""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

STORE = Path(os.environ["PARTS_STORE"])
BUILDER = ["flake-parts-builder", "add", "--disable-base", "-I", STORE]


def run(*args, cwd):
    subprocess.run(args, cwd=cwd, check=True)


def compose(project, target, parts, adding):
    project.mkdir()
    # The upstream init command supplies a different flake and bootstrap.
    subprocess.run(
        [*BUILDER, "-p", parts, project], check=True, stdout=subprocess.DEVNULL
    )
    # Collect only builder output before copying any project-owned README files.
    fragments = []
    for fragment in sorted(project.glob("README.*.md")):
        # README.<part>.md defaults to development. An optional suffix selects another section.
        _, _, section = fragment.stem.removeprefix("README.").partition(".")
        fragments.append((section or "development", fragment.read_text().strip()))
        fragment.unlink()
    if adding:
        if not all(
            (target / f).is_file()
            for f in ("eval.nix", "nix/tack.nix", ".tack/pins.lock.json")
        ):
            sys.exit("Run add from the root of a project created by flake-template.")
        # Copy the same tracked sources that Nix sees. Never copy .git or local caches.
        tracked = subprocess.check_output(["git", "ls-files", "-z"], cwd=target)
        for name in tracked.split(b"\0"):
            if not name:
                continue
            path = Path(os.fsdecode(name))
            source = target / path
            dest = project / path
            if source.is_symlink() or source.is_dir():
                continue
            if dest.exists():
                if dest.read_bytes() != source.read_bytes():
                    sys.exit(f"Part conflicts with {path}")
            elif source.exists():
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(source, dest)
        return fragments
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
    return fragments


def extend_readme(project, fragments):
    path = project / "README.md"
    for section, text in fragments:
        marker = f"<!-- flake-template:{section} -->"
        original = path.read_text() if path.exists() else ""
        if original.count(marker) == 1:
            path.write_text(original.replace(marker, f"{text}\n\n{marker}"))
        else:
            print("No unique README marker. Suggested addition:", text, sep="\n")


def install(project, target, adding):
    files = [
        p.relative_to(project)
        for p in project.rglob("*")
        if p.is_file() and ".git" not in p.relative_to(project).parts
    ]
    updates = []
    for path in files:
        dest = target / path
        if any(
            p.is_symlink() or (p.exists() and not p.is_dir())
            for p in dest.parents
            if p.is_relative_to(target)
        ):
            sys.exit(f"Unsafe destination for {dest}")
        if (
            adding
            and dest.is_file()
            and (project / path).read_bytes() == dest.read_bytes()
        ):
            continue
        generated = path.parts[0] in {".tack", ".zed"} or str(path) in {
            ".gitattributes",
            "default.nix",
            "shell.nix",
            "nixd.nix",
        }
        if dest.is_symlink() or (
            dest.exists() and path != Path("README.md") and not (adding and generated)
        ):
            sys.exit(f"File already exists: {dest}")
        updates.append(path)
    if not updates:
        return
    target.mkdir(parents=True, exist_ok=True)
    if not (target / ".git").exists():
        run("git", "init", "-q", cwd=target)
    for path in updates:
        dest = target / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes((project / path).read_bytes())
    # Make new files visible to flakes without staging their contents.
    run("git", "add", "-N", "--", *updates, cwd=target)


def main():
    parser = argparse.ArgumentParser(prog="flake-template")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list")
    init = commands.add_parser("init")
    init.add_argument("directory", type=Path)
    init.add_argument("-p", "--parts", default="default")
    add = commands.add_parser("add")
    add.add_argument("parts")
    add.set_defaults(directory=Path.cwd())
    args = parser.parse_args()
    available = {p.name for p in (STORE / "flake-parts").iterdir()}
    available.discard("rust")
    if args.command == "list":
        print(*sorted(available), sep="\n")
        return
    target = args.directory.resolve()
    if not re.fullmatch("[a-zA-Z0-9][a-zA-Z0-9_.-]*", target.name):
        parser.error(
            "Use a project name with letters, digits, periods, underscores or hyphens."
        )
    adding = args.command == "add"
    selected = set(args.parts.split(","))
    if adding and "default" in selected:
        parser.error("The default part is already installed.")
    if not adding:
        selected.add("default")
    if unknown := selected - available:
        parser.error(f"Unknown parts: {', '.join(sorted(unknown))}")
    rust = any(
        (STORE / "flake-parts" / part / "Cargo.toml").exists() for part in selected
    )
    if "rust-msrv" in selected and not rust:
        if not adding or not (target / "nix/rust/toolchain.nix").is_file():
            parser.error("Select a Rust layout before adding rust-msrv.")
        if (target / "nix/rust/msrv").exists():
            parser.error("The rust-msrv part is already installed.")
    if rust and (target / "Cargo.toml").exists():
        parser.error("A Cargo project already exists.")
    if rust and not re.fullmatch("[a-zA-Z][a-zA-Z0-9_-]*", target.name):
        parser.error("Use a Rust package name starting with a letter.")
    with tempfile.TemporaryDirectory() as tmp:
        project = Path(tmp) / target.name
        fragments = compose(project, target, ",".join(sorted(selected)), adding)
        extend_readme(project, fragments)
        run("git", "init", "-q", cwd=project)
        run("git", "add", ".", cwd=project)
        run("nix", "run", ".#write-lock", cwd=project)
        if rust:
            run("nix", "run", ".#generate-cargo", cwd=project)
            run("git", "add", "Cargo.lock", "Cargo.nix", cwd=project)
        run("nix", "run", ".#write-files", cwd=project)
        install(project, target, adding)


if __name__ == "__main__":
    # Child Nix commands do not inherit the flake's nixConfig.
    os.environ["NIX_CONFIG"] = (
        os.environ.get("NIX_CONFIG", "") + "\nextra-experimental-features = pipe-operators"
    )
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
