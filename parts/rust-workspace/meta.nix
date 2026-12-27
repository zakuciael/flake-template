{
  description = "Rust CLI and library workspace";
  dependencies = [ "rust" ];
  conflicts = [
    "rust-bin"
    "rust-lib"
  ];
}
