<p align="center">
  <img src="assets/icon.svg" width="112" height="112" alt="" />
</p>

<h1 align="center">rust-workspace</h1>

<h4 align="center">
  Describe what rust-workspace does.
</h4>

<p align="center">
  <a href="#usage">Usage</a> •
  <a href="#development">Development</a> •
  <a href="#editor-support">Editor support</a> •
  <a href="#generated-files">Generated files</a> •
  <a href="#directory-structure">Directory structure</a> •
  <a href="#license">License</a>
</p>

## Usage

Open the [development shell](#development) in the repository root.
List the available tasks and run the project checks.

```shell
just
just check
```

## Development

Use [Nix](https://nixos.org/download/) on `x86_64-linux` with `nix-command` and `flakes` enabled.
Enable `pipe-operators` or accept the flake setting when prompted.
The binary cache at [cache.zakku.eu](https://cache.zakku.eu) is optional.

Run `nix develop` to load the tools and install Git hooks.

If you use [direnv](https://direnv.net/), review `.envrc` and run `direnv allow`.

For legacy commands such as `nix-shell` and `nix-build`, pass
`--extra-experimental-features pipe-operators` or enable it in your Nix configuration.

### Commands

Run `just` to list all recipes.

| Command | What it does |
| --- | --- |
| `just fmt` | Format project files with treefmt. |
| `just check` | Run the same flake checks as CI. |
| `just generate` | Refresh generated project files. |
| `just lock` | Sync Nix inputs and keep existing revisions. |
| `just update nixpkgs` | Update only nixpkgs. Omit the name to update all inputs. |

Tack can use the access tokens and netrc file configured in Nix to avoid
anonymous GitHub rate limits. Set `TACK_NIX_CONF_TOKENS=0` to opt out.
Set `SSL_CERT_FILE` to use a custom CA bundle.

### Rust

The shell and Nix builds use the `stable` channel from `rust-toolchain.toml`.
The locked [rust-overlay](https://github.com/oxalica/rust-overlay) revision
selects the compiler version. Run `just update rust-overlay` and reload the shell
to pick up a newer stable release.

```shell
just build
just test
just clippy
```

`just test` runs workspace tests with [Nextest](https://nexte.st/).
Cargo runs the documentation tests for library targets.

After you change a manifest or `Cargo.lock`, run `just generate` to refresh
`Cargo.nix` with [crate2nix](https://github.com/nix-community/crate2nix).
Commit both generated files with your changes.

#### Minimum supported Rust version

Development uses stable Rust. Once the project has code, run `just msrv-find`
to find a candidate [minimum supported Rust version](https://doc.rust-lang.org/cargo/reference/rust-version.html)
(MSRV). [cargo-msrv](https://github.com/foresterre/cargo-msrv) uses rustup to
download and cache compilers. The search starts at Rust 1.85.0 for edition 2024.
It ignores existing version declarations and leaves the manifests unchanged.

Choose a version you can support. For example, if Rust 1.85.0 works, run

```shell
just msrv-set 1.85
just generate
just check
```

`just msrv-set` writes `package.rust-version` for a single crate. In a workspace,
it sets `workspace.package.rust-version` and makes **all members** inherit it.
Use the same command to change the version.

Once you declare a minimum, `just check` and CI run `cargo check` on that
compiler with all workspace targets, default features and locked dependencies.
Add checks for other feature combinations or platforms you support.
Review dependency updates against the minimum. Announce increases in the
release notes so users can plan their upgrades.

<!-- flake-template:development -->

### Editor support

After you approve `.envrc`, configure your editor to load the project environment
automatically. Without direnv, start the editor from `nix develop`.

#### Zed

[Zed loads direnv directly](https://zed.dev/docs/reference/all-settings#direnv-integration)
by default. No extension is required. If you approved `.envrc` while the project
was open, reopen the project. If tasks still cannot find `just`, check that
`"load_direnv": "direct"` is set in your user settings.
Use `"shell_hook"` only if you configured the [direnv shell hook](https://direnv.net/docs/hook.html).

Define tasks in `nix/zed.nix` and run `just generate`. Use a command string
for a simple task. For more control, set `command` and any other
[Zed task options](https://zed.dev/docs/tasks). The task name supplies the label.

#### JetBrains IDEs

Use [direnv Everywhere](https://plugins.jetbrains.com/plugin/33482-direnv-everywhere)
to load the project environment for local builds, tests and run configurations.

1. Make sure the IDE can find `direnv` on `PATH`. The plugin works without a shell hook.
1. Install the plugin from **Settings → Plugins → Marketplace**. Open the project
   root and approve `.envrc` after reviewing it.
1. Wait for the direnv indicator in the status bar before starting a task.
   Click it to inspect the loaded variables or reload the environment.
1. Select the project SDK, interpreter or toolchain for indexing. Accept the
   plugin's suggestion if it matches the development shell. A working terminal
   alone does not confirm that the IDE uses the same tools.

Check the [maintainers’ list of supported IDEs](https://github.com/salatmaster/direnv-jetbrains-plugin#getting-started)
and [Marketplace compatibility](https://plugins.jetbrains.com/plugin/33482-direnv-everywhere/versions)
for your IDE build. If the plugin is unavailable, quit the IDE and launch it
from the development shell.

##### Troubleshooting

- In **PyCharm**, if **Run** works but **Debug** lacks the environment, switch from
  `debugpy` to `pydevd` in [Python Debugger settings](https://github.com/salatmaster/direnv-jetbrains-plugin/issues/43).
- For **Docker and SSH interpreters**, configure the environment on the target.
  These interpreters bypass the local plugin.
- If your shell already loads direnv or `.envrc` exports secrets, turn off
  **Apply environment to the built-in terminal** under
  **Settings → Tools → direnv** in plugin 0.5.0 or later. The IDE can
  [log injected values](https://github.com/salatmaster/direnv-jetbrains-plugin/issues/42).

#### Vim and Neovim

##### Vim

Install [direnv.vim](https://github.com/direnv/direnv.vim). It loads the environment
when Vim starts and when you change the working directory. To switch projects,
use `:cd /path/to/project`. Run `:DirenvExport` to refresh the environment.

The plugin loads asynchronously. Check `:echo exepath('nixd')` before opening
a Nix file. With [vim-lsp](https://github.com/prabirshrestha/vim-lsp), register
`nixd` for the `nix` file type and check `:LspStatus`.

##### Neovim

Install [actionshrimp/direnv.nvim](https://github.com/actionshrimp/direnv.nvim)
and configure it before enabling language servers. The default `BufEnter` event
can fire after the first server starts. Use `BufReadPre` to load the environment
before reading the file. The first open can pause while Nix builds the shell.

```lua
require("direnv-nvim").setup({
  buffer_setup = { autocmd_event = "BufReadPre" },
})
```

If you use [NotAShelf/direnv.nvim](https://github.com/NotAShelf/direnv.nvim)
from Nixpkgs, its Lua module and settings differ. Use this configuration instead.
It restarts language servers after the environment loads.

```lua
require("direnv").setup({
  autoload_direnv = true,
  auto_restart_lsp = true,
})
```

For Neovim 0.11.3 or later with [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig),
add `vim.lsp.enable("nixd")` to your Lua configuration. Open `flake.nix` and run
`:checkhealth vim.lsp` to check the connection.

##### Troubleshooting Vim and Neovim

If the first file has no completion, check `:echo exepath('nixd')`. If the path
is missing or points to a global installation, run `direnv status` in the project
root. Check that `.envrc` is approved and restart the language server after the
plugin loads.

If the server still fails, try `direnv exec . vim .` or `direnv exec . nvim .`
from the project root. This loads the environment before the editor starts.
If completion now works, check the plugin load order. This fallback also helps
if a global `nixd` crashes when NotAShelf restarts it.

On NixOS, [servers installed by Mason can fail to run](https://github.com/mason-org/mason.nvim/issues/428).
Set `PATH = "append"` in Mason's setup to prefer the shell tools, then restart Neovim.

#### Language servers for Rust

Zed uses the shell's `rust-analyzer`. In Vim, select the same executable for Rust files.
In Neovim with nvim-lspconfig, add `vim.lsp.enable("rust_analyzer")`.
If the server [cannot find rustc](https://github.com/neovim/nvim-lspconfig/issues/4465),
check `:echo exepath('rustc')` and restart `rust-analyzer` after the direnv plugin loads.

#### RustRover

Open the directory containing the root `Cargo.toml`. With direnv Everywhere
[0.3.2 or later](https://github.com/salatmaster/direnv-jetbrains-plugin/releases/tag/v0.3.2),
accept the suggested Rust toolchain and standard library for this project.
RustRover uses the sources from `RUST_SRC_PATH` for code completion and
navigation in the standard library.

Without the plugin, start RustRover from the development shell.
On NixOS, run `rust-rover .` from the project root.

If RustRover cannot find the compiler or standard library, run `just toolchain`.
In [**Settings → Rust**](https://www.jetbrains.com/help/rust/rust-toolchain.html),
enter the paths under **Toolchain location** and **Standard library**.
Refresh these paths after a toolchain update.

<!-- flake-template:editors -->

### Generated files

Run `just lock` after changing Nix inputs. Use `just generate` for the other files.
Commit generated files with their sources.

| Source | Generated files |
| --- | --- |
| Input declarations in `nix/` | `.tack/pins.toml`, `.tack/pins.lock.json` |
| `nix/files.nix` | `.gitattributes`, `default.nix`, `shell.nix`, `nixd.nix` |
| Zed settings and tasks in `nix/` | `.zed/settings.json`, `.zed/tasks.json` |

### Directory structure

```text
.
├── nix/         # Flake modules
├── eval.nix     # Load Tack inputs and evaluate the modules
├── default.nix  # Expose the default package to nix-build
├── shell.nix    # Expose the development shell to nix-shell
├── nixd.nix     # Expose nixpkgs and flake-parts options to nixd
└── flake.nix    # Expose project outputs to the Nix CLI
```

## License

Choose a license for rust-workspace before publishing.
Add its terms to `LICENSE` and replace this paragraph with the license name and link.
