"""Refresh snapshots with the CLI or check them against the tested parts."""

import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def run(*args, cwd):
    return subprocess.check_output(args, cwd=cwd, text=True).strip()


def require_clean_examples():
    if run(
        "git", "status", "--porcelain", "--ignored", "-uall", "--", "examples", cwd="."
    ):
        sys.exit("Save your local changes in examples/ before regenerating.")


def update_examples(root, paths):
    if not Path("nix/examples/examples.py").is_file():
        sys.exit("Run this command from the flake-template repository root.")
    require_clean_examples()
    for path in paths:
        group, layout = path.parts
        options = [] if group == "standard" else group.split("+")
        parts = ",".join([layout, *options])
        project = root / path
        print(f"Generating {project.relative_to(root)}", flush=True)
        run("flake-template", "init", project, "-p", parts, cwd=root)
        shutil.rmtree(project / ".git")
    # Replace only clean snapshots. Check after generation in case someone
    # started editing an example while the CLI was running.
    require_clean_examples()
    run("rsync", "-rc", "--delete", f"{root}/", "examples/", cwd=".")


def check_example(project, path, writers):
    # Reuse frozen optional inputs. All shared pins must match the template.
    snapshot = Path(os.environ["EXAMPLES"]) / path
    lock = Path(".tack/pins.lock.json")
    pins = json.loads((snapshot / lock).read_text())
    base = json.loads((project / lock).read_text())
    for name in (pins.keys() & base.keys()) - {"$declared"}:
        if pins[name] != base[name]:
            sys.exit(f"Stale {name} pin in {path}. Run just examples.")
    shutil.copyfile(snapshot / lock, project / lock)
    run("git", "init", "-q", cwd=project)
    run(writers["lock"], cwd=project)
    run(writers["files"], cwd=project)
    diff = subprocess.run(
        ["diff", "-qr", "--exclude=.git", snapshot, project], check=False
    )
    if diff.returncode:
        sys.exit(f"Stale example {path}. Run just examples.")


if __name__ == "__main__":
    projects = Path(sys.argv[1])
    paths = sorted(path.relative_to(projects) for path in projects.glob("*/*"))
    if sys.argv[2:3] == ["--update"]:
        with tempfile.TemporaryDirectory() as tmp:
            sys.exit(update_examples(Path(tmp), paths))
    writers = json.loads(os.environ["WRITERS"])
    actual = {Path(group) / name for group in writers for name in writers[group]}
    if actual != set(paths):
        sys.exit("Example layouts changed. Run just examples.")
    for path in paths:
        check_example(projects / path, path, writers[path.parent.name][path.name])
