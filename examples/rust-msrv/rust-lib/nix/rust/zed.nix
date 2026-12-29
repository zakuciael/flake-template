{
  perSystem = { clippy, ... }: {
    zed = {
      settings.languages.Rust.language_servers = [
        "rust-analyzer"
        "..."
      ];
      settings.lsp.rust-analyzer = {
        binary.path = "rust-analyzer";
        initialization_options = {
          check.command = "clippy";
          cargo.allTargets = true;
        };
      };
      tasks = {
        "Test Rust crates" = "just test";
        "Run Clippy" = clippy;
      };
    };
  };
}
