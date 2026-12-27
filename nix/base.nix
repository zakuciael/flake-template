{ inputs, ... }:
{
  imports = [ (inputs.import-tree ../parts/default/nix) ];
}
