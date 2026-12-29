"""Exercise every compatible combination of layouts and optional parts."""

import itertools
import json
import os
import runpy
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def run(*args, cwd, ok=True):
    result = subprocess.run(
        args,
        check=ok,
        cwd=cwd,
        stdout=subprocess.PIPE,
        stderr=None if ok else subprocess.PIPE,
        text=True,
    )
    if not ok and result.returncode == 0:
        raise AssertionError(f"Unexpected success: {args}")
    return result.stdout.strip()


def check_readme(project, rust):
    lines = (project / "README.md").read_text().splitlines()
    for heading in ("### Rust", "#### RustRover"):
        assert lines.count(heading) == int(rust)


def check_files(project, rust, effects):
    settings = json.loads((project / ".zed/settings.json").read_text())
    pins = json.loads((project / ".tack/pins.lock.json").read_text())
    assert ("nixbot-effects" in pins) == effects
    assert ("rust-overlay" in pins) == rust
    assert ("rust-analyzer" in settings["lsp"]) == rust
    tasks = json.loads((project / ".zed/tasks.json").read_text())
    assert any(task["command"] == "just check" for task in tasks)
    assert any("cargo clippy" in task["command"] for task in tasks) == rust
    nixd = settings["lsp"]["nixd"]["settings"]
    pkgs = nixd["nixpkgs"]["expr"]
    options = nixd["options"]
    top = options["flake-parts"]["expr"]
    system = options["flake-parts-per-system"]["expr"]
    expr = f"({pkgs}) ? hello && ({top}) ? flake-file && ({system}) ? treefmt"
    assert run("nix-instantiate", "--eval", "-E", expr, cwd=project) == "true"
    check_readme(project, rust)
    assert (project / "Cargo.nix").exists() == rust
    assert not (project / "AGENTS.md").exists()
    assert "flake-parts-builder" not in pins
    assert (project / ".envrc").is_file()
    assert 'src="assets/icon.svg"' in (project / "README.md").read_text()
    assert (project / "assets/icon.svg").is_file()
    generated = ["nixd.nix", ".zed/settings.json", ".tack/pins.lock.json"]
    if rust:
        generated.extend(["Cargo.lock", "Cargo.nix"])
    attrs = run(
        "git", "check-attr", "linguist-generated", "--", *generated, cwd=project
    )
    assert all(line.endswith(": true") for line in attrs.splitlines())


def check_project(project, parts):
    rust = "rust" in parts
    effects = "nixbot-effects" in parts
    print(f"Testing {parts}", flush=True)
    run("flake-template", "init", project, "-p", parts, cwd=project.parent)
    check_files(project, rust, effects)
    run("git", "add", ".", cwd=project)
    for name in ("default.nix", "shell.nix", "nixd.nix"):
        (project / name).unlink()
    run("nix", "develop", "-c", "just", "generate", cwd=project)
    run("git", "diff", "--exit-code", cwd=project)
    run("nix", "flake", "check", cwd=project)
    shell = run(
        "nix", "eval", "--raw", ".#devShells.x86_64-linux.default.drvPath", cwd=project
    )
    assert shell == run("nix-instantiate", "shell.nix", cwd=project)
    if effects:
        jobs = run(
            "nix",
            "eval",
            "--json",
            ".#herculesCI",
            "--apply",
            "f: f { primaryRepo = {}; }",
            cwd=project,
        )
        assert not any(json.loads(jobs).values())
    if not rust:
        run("nix-instantiate", "default.nix", cwd=project, ok=False)
        return
    if "rust-msrv" in parts:
        checks = ".#checks.x86_64-linux"
        enabled = run(
            "nix", "eval", "--json", checks, "--apply", "c: c ? msrv", cwd=project
        )
        assert enabled == "false"
        run("nix", "develop", "-c", "just", "msrv-set", "1.85", cwd=project)
        run("nix", "build", "--no-link", checks + ".msrv", cwd=project)
    package = run("nix", "eval", "--raw", ".#default.drvPath", cwd=project)
    assert package == run("nix-instantiate", "default.nix", cwd=project)
    readme = project / "README.md"
    readme.write_text(readme.read_text() + "\nLocal project notes.\n")
    (project / "docs").mkdir()
    (project / "docs/guide.md").write_text("Guide\n")
    run("git", "add", "docs", cwd=project)
    assert package == run("nix", "eval", "--raw", ".#default.drvPath", cwd=project)
    source = next(project.glob("crates/core/src/lib.rs"), None) or next(
        (project / "src").glob("*.rs")
    )
    source.write_text(source.read_text() + "\n// Edit the crate.\n")
    assert package != run("nix", "eval", "--raw", ".#default.drvPath", cwd=project)


def check_add(root):
    run("flake-template", "init", "invalid", "-p", "rust-msrv", cwd=root, ok=False)
    for first, second in [
        ("rust-bin", "nixbot-effects"),
        ("nixbot-effects", "rust-bin"),
    ]:
        project = root / first
        run("flake-template", "init", project, "-p", first, cwd=root)
        readme = project / "README.md"
        readme.write_text(readme.read_text() + "\nMy notes.\n")
        notes = project / "README.rust.md"
        notes.write_text("Personal notes.\n")
        run("git", "add", notes, cwd=project)
        before = json.loads((project / ".tack/pins.lock.json").read_text())
        run("flake-template", "add", second, cwd=project)
        check_files(project, True, True)
        after = json.loads((project / ".tack/pins.lock.json").read_text())
        assert all(after[k] == v for k, v in before.items() if k != "$declared")
        assert "My notes." in readme.read_text()
        assert notes.read_text() == "Personal notes.\n"
        assert "Personal notes." not in readme.read_text()
        run("nix", "flake", "check", cwd=project)
        run("git", "add", ".", cwd=project)
        run("flake-template", "add", "rust-lib", cwd=project, ok=False)
        run("git", "diff", "--exit-code", cwd=project)
        run("flake-template", "add", "rust-msrv", cwd=project)
        assert (project / "nix/rust/msrv/default.nix").is_file()
        assert "rust-version" not in (project / "Cargo.toml").read_text()


def combinations():
    for layout, effects in itertools.product(
        ("default", "rust-bin", "rust-lib", "rust-workspace"), (False, True)
    ):
        suffix = ",nixbot-effects" if effects else ""
        yield layout + suffix
        if layout != "default":
            yield layout + ",rust-msrv" + suffix


def check_parts(root, script):
    cli = runpy.run_path(script)
    for parts in combinations():
        layout, *options = parts.split(",")
        path = Path("+".join(options) or "standard") / layout
        project = root / path
        project.parent.mkdir(exist_ok=True)
        selected = ",".join(sorted(set(parts.split(",")) | {"default"}))
        fragments = cli["compose"](
            project, root / "destination" / project.name, selected, False
        )
        cli["extend_readme"](project, fragments)
        rust = "rust" in parts
        assert (project / "nix/effects.nix").exists() == ("nixbot-effects" in parts)
        assert (project / "nix/rust").exists() == rust
        assert (project / "nix/rust/msrv").exists() == ("rust-msrv" in parts)
        check_readme(project, rust)
        for module in project.glob("nix/**/*.nix"):
            run("nix-instantiate", "--parse", module, cwd=project)
        if rust:
            run("cargo", "generate-lockfile", "--offline", cwd=project)
            run("crate2nix", "generate", cwd=project)
        # Save the composed files before Cargo creates target/.
        shutil.copytree(project, Path(os.environ["out"]) / path)
        if rust:
            run("bash", "nix/rust/test.sh", cwd=project)
    # Existing project artwork must survive initialization.
    target = root / "existing"
    (target / "assets").mkdir(parents=True)
    (target / "assets/icon.svg").write_text("<svg/>")
    cli["compose"](root / "preview", target, "default", False)
    assert not (root / "preview/assets/icon.svg").exists()
    conflict = root / "conflict"
    conflict.mkdir()
    run(*cli["BUILDER"], "-p", "rust-bin,rust-lib", conflict, cwd=root, ok=False)
    assert not list(conflict.iterdir())


if __name__ == "__main__":
    # Child Nix commands do not inherit the flake's nixConfig.
    os.environ["NIX_CONFIG"] = (
        os.environ.get("NIX_CONFIG", "") + "\nextra-experimental-features = pipe-operators"
    )
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        if script := os.getenv("TEMPLATE_CLI_SCRIPT"):
            sys.exit(check_parts(root, script))
        for index, parts in enumerate(combinations()):
            check_project(root / f"demo-{index}", parts)
        check_add(root)
