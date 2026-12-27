# The legacy entry points need the same inputs without going through builtins.getFlake.
{
  flakeSelf ? null,
  tackOverrides ? { },
}:
let
  pins = import ./.tack { overrides = tackOverrides; };
  inputs = pins // {
    self = outputs // {
      inherit inputs;
      outPath = if flakeSelf == null then ./. else flakeSelf.outPath;
    };
  };
  outputs = ./nix |> pins.import-tree |> pins.flake-parts.lib.mkFlake { inherit inputs; };
in
{
  inherit inputs outputs;
}
