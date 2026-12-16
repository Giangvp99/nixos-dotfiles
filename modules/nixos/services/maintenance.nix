{ config
, lib
, pkgs
, ...
}:

let
  cfg = config.my.services.maintenance;
in
{
  options.my.services.maintenance = {
    enable = lib.mkEnableOption "system maintenance tooling";

    flakeDirectory = lib.mkOption {
      type = lib.types.str;
      default = config.my.paths.repository;
      description = "Directory containing the system flake.";
    };

    checkUser = lib.mkOption {
      type = lib.types.str;
      description = "Repository owner used for scheduled update checks.";
    };

    autoUpdateCheck = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Periodically test flake updates in an isolated temporary copy.
        The live configuration repository is not modified.
      '';
    };

    updateCheckCalendar = lib.mkOption {
      type = lib.types.str;
      default = "Sun 10:00";
      description = "systemd calendar expression for update checks.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      git
      nix-output-monitor
      nvd
    ];

    systemd.services.nixos-update-check =
      lib.mkIf cfg.autoUpdateCheck {
        description = "Test NixOS updates in an isolated temporary tree";

        serviceConfig = {
          Type = "oneshot";
          User = cfg.checkUser;
          PrivateTmp = true;
          Nice = 10;
          IOSchedulingClass = "idle";
        };

        path = with pkgs; [
          coreutils
          git
          gnutar
          nix
        ];

        script = ''
          set -euo pipefail

          source_dir=${lib.escapeShellArg cfg.flakeDirectory}
          host=${lib.escapeShellArg config.networking.hostName}

          changes=$(git --no-optional-locks -C "$source_dir" status --porcelain=v1 --untracked-files=no) || {
            echo "Cannot inspect Git repository at $source_dir; update check failed." >&2
            exit 1
          }
          if [[ -n "$changes" ]]; then
            echo "Skipping update check: tracked files have uncommitted changes."
            exit 0
          fi

          work_dir=$(mktemp -d)

          cleanup() {
            rm -rf "$work_dir"
          }

          trap cleanup EXIT

          git -C "$source_dir" archive HEAD | tar -x -C "$work_dir"

          cd "$work_dir"

          echo "Updating temporary flake copy..."
          nix flake update

          echo "Building updated system..."
          nix build \
            ".#nixosConfigurations.$host.config.system.build.toplevel" \
            --no-link

          echo "Update check completed successfully."
          echo "Run 'nixosctl update' manually to update the live repository."
        '';
      };

    systemd.timers.nixos-update-check =
      lib.mkIf cfg.autoUpdateCheck {
        wantedBy = [
          "timers.target"
        ];

        timerConfig = {
          OnCalendar = cfg.updateCheckCalendar;
          Persistent = true;
          RandomizedDelaySec = "30m";
        };
      };
  };
}
