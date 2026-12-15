{ config, pkgs, ... }:
let
  rules = config.age.secrets.gitleaks.path;
  check = pkgs.writeShellScript "gitleaks-pre-commit" ''
    if [ ! -s "${rules}" ] || [ ! -r "${rules}" ]; then
      echo "Gitleaks rules unavailable. Check Home Manager agenix activation." >&2
      exit 1
    fi
    exec ${pkgs.gitleaks}/bin/gitleaks git --pre-commit --staged \
      --config "${rules}" --redact=100 --verbose --no-banner --log-level warn
  '';
in
{
  imports = [
    ./agenix.nix
  ];

  home.packages = [ pkgs.gitleaks ];
  age.secrets.gitleaks.file = ../../secrets/gitleaks.age;

  programs.git.settings.hook.gitleaks = {
    event = "pre-commit";
    command = "${check}";
  };
}
