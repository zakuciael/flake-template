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
