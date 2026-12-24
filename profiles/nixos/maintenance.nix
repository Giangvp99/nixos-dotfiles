{
  imports = [
    ../../modules/nixos/services/maintenance.nix
    ../../modules/nixos/services/scripts.nix
  ];

  my.services.maintenance.enable = true;
  my.services.scripts.enable = true;
  my.services.maintenance = {
    autoUpdateCheck = true;
    updateCheckCalendar = "Sun 10:00";
  };
}
