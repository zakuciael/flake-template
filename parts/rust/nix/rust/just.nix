{
  perSystem = { toolchain, ... }: {
    just-flake.features.rust = {
      enable = true;
      justfile = /* just */ ''
        # Build the default crate with Nix
        build:
            nix build

        # Run the workspace tests
        test:
            bash nix/rust/test.sh

        # Lint all workspace targets
        clippy:
            cargo clippy --workspace --all-targets --locked

        # Show the paths for RustRover
        toolchain:
            @echo "Toolchain location: ${toolchain}/bin"
            @echo "Standard library: $RUST_SRC_PATH"
      '';
    };
  };
}
