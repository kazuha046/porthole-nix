self:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.porthole;
in
{
  options.programs.porthole = {
    enable = lib.mkEnableOption "Porthole";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "inputs.porthole.packages.${pkgs.stdenv.hostPlatform.system}.default";
      description = "The Porthole package to install.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];
  };
}
