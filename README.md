<p align="center">
  <img src="assets/icon.svg" width="112" height="112" alt="" />
</p>

<h1 align="center">flake-template</h1>

<h4 align="center">
  My personal template for starting Nix projects.
</h4>

## Start a project

Run the CLI from GitHub to create a project with a Nix development shell,
Git hooks, a formatter and Zed tasks. The CLI copies the selected parts into
your repository. You can build and maintain the project independently.

### Requirements

Use Nix on `x86_64-linux` with `nix-command` and `flakes` enabled.
Enable `pipe-operators` or accept the flake setting when Nix prompts you.
The binary cache at [cache.zakku.eu](https://cache.zakku.eu) is optional.

### Create a repository

Run these commands in the directory where you want to create `my-project`.

```shell
nix run github:zakuciael/flake-template -- init my-project
cd my-project
nix develop -c just check
```

Use `nix run github:zakuciael/flake-template -- list` to see the available parts.
To include parts at creation time, pass their names as a comma-separated list after `-p`.

### Initialize a new T3 Code repository

Run these commands from the repository root. The dot tells the CLI to use the
current directory.

```shell
nix run github:zakuciael/flake-template -- init .
git diff
nix develop -c just check
```

The CLI replaces the T3 Code starter README and preserves any README you edited.
It keeps `assets/icon.svg` and supplies a placeholder if the file is missing.
It runs `git add -N` so Nix can see the new files before you stage their contents.

### Instructions for coding agents

Give the agent this prompt from the new project's root.

```text
Initialize this repository with github:zakuciael/flake-template.
Inspect the existing files first. Preserve my edits and assets/icon.svg.
Run `nix run github:zakuciael/flake-template -- list` to see the available parts.
For Rust, choose one of rust-bin, rust-lib or rust-workspace.
Add rust-msrv if the project needs a minimum supported Rust version.
Include nixbot-effects only for custom CI jobs.
Run `nix run github:zakuciael/flake-template -- init .` once. If you selected parts,
append -p and their comma-separated names to that command.
Review the diff, run `nix develop -c just check` and report any failures.
```

## Browse the examples

| Layout | Standard | With NixBot effects |
| --- | --- | --- |
| Base | [default](examples/standard/default/) | [default](examples/nixbot-effects/default/) |
| Binary | [rust-bin](examples/standard/rust-bin/) | [rust-bin](examples/nixbot-effects/rust-bin/) |
| Library | [rust-lib](examples/standard/rust-lib/) | [rust-lib](examples/nixbot-effects/rust-lib/) |
| Workspace | [rust-workspace](examples/standard/rust-workspace/) | [rust-workspace](examples/nixbot-effects/rust-workspace/) |

The [MSRV examples](examples/rust-msrv/) cover all three Rust layouts.
The [MSRV examples with NixBot effects](examples/rust-msrv+nixbot-effects/)
also include custom CI configuration.

The snapshots share this repository's Git root. Generate a separate project
before trying hooks or commands that write files.

## Development

### Load the shell with direnv

If you use [direnv](https://direnv.net/), review `.envrc` and run `direnv allow`
in the project root. Then [set up your editor](#editor-support) to load
the environment automatically.

### Project commands

From your project root, run `nix develop` to enter the shell. Run `just` to list the available recipes.

| Command | When to use it |
| --- | --- |
| `just fmt` | Format your changes with treefmt. |
| `just check` | Run the flake checks before pushing. |
| `just generate` | Refresh generated files after changing their sources. |
| `just lock` | Sync Tack declarations while keeping existing pins. |
| `just update nixpkgs` | Advance one input. Omit the name to update all inputs. |

Tack reads Nix access tokens and the configured netrc file by default.
Set `TACK_NIX_CONF_TOKENS=0` to disable this. Set `SSL_CERT_FILE` to supply a custom CA bundle.

For legacy tools, enable `pipe-operators` in your Nix configuration or pass
`--extra-experimental-features pipe-operators` to `nix-shell` and `nix-build`.
The base project needs a default package before you can use `nix-build`.

### Editor support

Review `.envrc` and run `direnv allow` in the project root before opening the editor.

- **Zed** has [built-in direnv support](https://zed.dev/docs/reference/all-settings#direnv-integration).
  Keep `load_direnv` set to `"direct"`. Reopen the project if you approved it after opening Zed.
- For **Vim**, install [direnv.vim](https://github.com/direnv/direnv.vim). It follows the working directory.
  Use `:cd /path/to/project` to switch projects inside Vim.
- For **Neovim**, install [actionshrimp/direnv.nvim](https://github.com/actionshrimp/direnv.nvim).
  Set `buffer_setup.autocmd_event` to `"BufReadPre"` so the environment loads
  before the first language server starts.
- **JetBrains IDEs** can use [direnv Everywhere](https://plugins.jetbrains.com/plugin/33482-direnv-everywhere).
  Install it from **Settings → Plugins → Marketplace** and check the direnv indicator
  in the status bar. Select the project's SDK or interpreter separately for indexing.
  In **RustRover**, accept the suggested Rust toolchain and standard library.
  If either is missing, run `just toolchain` in the generated project's development shell.

See the [workspace editor guide](examples/standard/rust-workspace/README.md#editor-support)
for JetBrains compatibility, RustRover setup and Vim and Neovim plugin settings.

#### Zed tasks

To add Zed tasks, create `nix/tasks.nix` with the following module.
Stage the new file and run `just generate`. The task name supplies the label.

```nix
{
  perSystem.zed.tasks = {
    "List recipes" = "just";
    "Check in a new terminal" = {
      command = "just";
      args = [ "check" ];
      use_new_terminal = true;
    };
  };
}
```

### Rust

Choose one Rust layout. The project directory supplies the crate name.

| Part | Generated project |
| --- | --- |
| `rust-bin` | Executable in `src/main.rs`. |
| `rust-lib` | Library and tests in `src/lib.rs`. |
| `rust-workspace` | CLI in `crates/cli` and library in `crates/core` with shared lints. |

To create a workspace with custom CI support, run these commands from its parent directory.

```shell
nix run github:zakuciael/flake-template -- init my-workspace -p rust-workspace,nixbot-effects
cd my-workspace
nix build
nix build .#my-workspace-core
```

To add Rust to the base project instead, run these commands from `my-project`.
The directory name becomes the package name.

```shell
nix run github:zakuciael/flake-template -- add rust-lib
nix build .#my-project
```

The CLI inserts Rust instructions at the development and editor markers in the README.
If a marker is missing or duplicated, the CLI prints that section for you to place.

#### Build and test

The shell and Nix builds use the stable toolchain from the locked `rust-overlay` revision.
Run `just update rust-overlay` and reload the shell to update the compiler.
After changing dependencies, run `just generate` and commit `Cargo.lock` and `Cargo.nix` together.

Use `just build` for the default crate and `just clippy` for lints.
`just test` runs workspace tests with [Nextest](https://nexte.st/) and library doctests with Cargo.
In a workspace, the first entry in `workspace.default-members` selects the default.
If your build reads data outside `src/`, include it in `nix/rust/sources.nix`.

Git hooks run Clippy with your local Cargo cache and check that `Cargo.nix` is current.
CI builds each crate with crate2nix. It checks Clippy, tests and the generated build
graph in an isolated Nix build with dependencies from `Cargo.lock`.

#### Minimum supported Rust version

Use the optional `rust-msrv` part to set a [minimum supported Rust version](https://doc.rust-lang.org/cargo/reference/rust-version.html)
(MSRV) for a crate or an entire workspace. Include it with a Rust layout at
initialization or run this command from an existing Rust project's root.

```shell
nix run github:zakuciael/flake-template -- add rust-msrv
```

Reload the development shell. When the project has code, run `just msrv-find`.
Review the result before using `just msrv-set` to update the manifests.
Development stays on stable Rust. CI starts checking the declared compiler
once you set the version. See the [workspace example](examples/rust-msrv/rust-workspace/README.md#minimum-supported-rust-version)
for the commands and the scope of the check.

### CI

NixBot runs `nix flake check` by default. Run `just check` locally to catch failures
before pushing. Add builds, tests and lints to `perSystem.checks` in a module under `nix/`.

#### Custom jobs

For jobs that need [NixBot effects](https://github.com/zakuciael/nixbot-effects),
include `-p nixbot-effects` during initialization. To add the module to `my-project`,
run this command from its root before defining any jobs.

```shell
nix run github:zakuciael/flake-template -- add nixbot-effects
```

Define your jobs in `nix/effects.nix`. The module starts with no jobs enabled.

## Develop the template

Edit the shared modules in [parts/default/nix](parts/default/nix/).
This repository imports those modules too. The [CLI](nix/cli/) uses
[flake-parts-builder](https://github.com/tsandrini/flake-parts-builder) to compose the parts.

Run `nix build` from the repository root to build the CLI.

### Verify changes

Run `nix flake check` to test every combination in a sandbox.
The parts check parses the Nix modules, generates the Cargo build graphs and runs the Rust tests.

To test the published template, run `nix run github:zakuciael/flake-template#test`.
The integration suite creates Git repositories, enters their shells, regenerates
files and tests adding parts in both orders. It requires a Nix daemon and network access.
If GitHub limits anonymous requests, sign in with GitHub CLI and set
`GH_TOKEN="$(gh auth token)"` for the command.

### Refresh the examples

Start with a clean `examples/` directory. Run `just examples` from the template
repository's development shell to regenerate the snapshots with your local changes.
The CLI needs network access to resolve optional inputs.

Review the diff and commit the regenerated examples with your template change.
Run `nix build --no-link .#checks.x86_64-linux.examples` to check only the snapshots
and their prerequisites. The check uses the saved pins.

## License

This repository uses the [MIT License](LICENSE).
The CLI leaves the license choice to each generated project.
