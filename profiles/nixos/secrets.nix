{
  imports = [
    ../../modules/nixos/security/secrets.nix
  ];

  my.security.secrets.enable = true;
}
