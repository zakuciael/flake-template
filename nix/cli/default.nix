_: {
  perSystem =
    {
      pkgs,
      self',
      writePythonTool,
      ...
    }:
    {
      packages.default = writePythonTool {
        name = "flake-template";
        runtimeInputs = [
          pkgs.gitMinimal
          pkgs.nixfmt
          self'.packages.builder
        ];
        makeWrapperArgs = [
          "--set"
          "PARTS_STORE"
          self'.packages.flake-parts
          "--set"
          "FLAKE_ENTRY"
          ../../flake.nix
        ];
      } ./script.py;
    };
}
