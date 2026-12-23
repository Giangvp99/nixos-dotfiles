{
  imports = [
    ../../modules/nixos/services/brave-policy.nix
  ];

  my.services.bravePolicy.enable = true;
}
