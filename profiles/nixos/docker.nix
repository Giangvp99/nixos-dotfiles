{
  imports = [
    ../../modules/nixos/virtualization/docker.nix
  ];

  my.virtualization.docker.enable = true;
}
