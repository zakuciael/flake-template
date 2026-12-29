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
