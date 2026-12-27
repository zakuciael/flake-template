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
