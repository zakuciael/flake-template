{ inputs, lib, ... }:
{
  flake-file.inputs.nixbot-effects = {
    url = "github:zakuciael/nixbot-effects";
    tackType = "fetch";
  };

  # Allow the first write-lock to run before Tack has resolved this input.
  imports = lib.optionals (inputs ? nixbot-effects) [
    "${inputs.nixbot-effects}/flake-module"
    { hci-effects.jobs = { }; }
  ];
}
