{ config
, lib
, pkgs
, ...
}:

let
  cfg = config.my.services.scripts;
  backup = config.my.services.backup;
  backupTool = pkgs.writeShellApplication {
    name = "nixos-backup";
    runtimeInputs = [ pkgs.restic pkgs.coreutils pkgs.util-linux ];
    text = ''
      umask 077
      export RESTIC_REPOSITORY=${lib.escapeShellArg backup.restic.repository}
      export RESTIC_PASSWORD_FILE=${lib.escapeShellArg backup.restic.passwordFile}
      case "$1" in
        backup-init)
          dir=$(dirname "$RESTIC_PASSWORD_FILE")
          install -d -m 0700 "$dir"
          exec 9<"$dir"
          flock -x 9
          if [[ -e "$RESTIC_REPOSITORY" || -L "$RESTIC_REPOSITORY" ]]; then
            [[ -s "$RESTIC_PASSWORD_FILE" ]] || { echo "Missing password. Recover it from offline storage." >&2; exit 1; }
            restic snapshots
            exit 0
          fi
          if [[ ! -e "$RESTIC_PASSWORD_FILE" ]]; then
            (set -C; head -c 48 /dev/urandom | base64 > "$RESTIC_PASSWORD_FILE")
          fi
          [[ -s "$RESTIC_PASSWORD_FILE" ]] || { echo "Empty password file" >&2; exit 1; }
          chmod 0600 "$RESTIC_PASSWORD_FILE"
          restic init
          ;;
        backup-list) restic snapshots ;;
        backup-check) restic check ;;
        backup-restore)
          [[ $# == 2 && $2 =~ ^(latest|[0-9a-f]{8,64})$ ]] || { echo "Expected latest or snapshot ID" >&2; exit 1; }
          target=$(mktemp -d /var/tmp/nixos-restore.XXXXXXXX)
          echo "Restore directory: $target"
          restic restore "$2" --verify --target "$target"
          ;;
        *) exit 1 ;;
      esac
    '';
  };

  nixosctl = pkgs.writeShellApplication {
    name = "nixosctl";

    runtimeInputs = with pkgs; [
      git
      nix
      nixos-rebuild
      nix-output-monitor
      nvd
      coreutils
      util-linux
      systemd
      gnugrep
    ];

    text = ''
            set -euo pipefail

            host=${lib.escapeShellArg config.networking.hostName}
            flake=${lib.escapeShellArg cfg.flakeDirectory}

            require_clean_tree() {
              cd "$flake"

              local changes
              changes=$(git --no-optional-locks status --porcelain=v1 --untracked-files=no)
              if [[ -n "$changes" ]]; then
                echo "Configuration tree contains uncommitted changes."
                echo "Review them with: git status && git diff"
                exit 1
              fi
            }

            run_check() {
              cd "$flake"
              nix flake check --show-trace
            }

            command="''${1:-}"

            case "$command" in
              backup-init|backup|backup-list|backup-check|backup-restore)
                ${if backup.enable && !backup.packagesOnly then ''
                  if [[ "$command" == backup ]]; then
                    sudo systemctl start restic-backups-nixos.service
                  else
                    sudo ${backupTool}/bin/nixos-backup "$@"
                  fi
                '' else ''
                  echo "Manual backup is not configured on $host" >&2
                  exit 1
                ''}
                ;;
              build)
                cd "$flake"

                sudo nixos-rebuild build \
                  --flake "$flake#$host" \
                  --log-format internal-json 2>&1 \
                  | nom --json
                ;;

              test)
                cd "$flake"
                run_check

                sudo nixos-rebuild test \
                  --flake "$flake#$host" \
                  --log-format internal-json 2>&1 \
                  | nom --json
                ;;

              switch)
                cd "$flake"
                run_check

                old_system=$(readlink -f /run/current-system)

                sudo nixos-rebuild switch \
                  --flake "$flake#$host" \
                  --log-format internal-json 2>&1 \
                  | nom --json

                new_system=$(readlink -f /run/current-system)

                echo
                echo "== System changes =="
                nvd diff "$old_system" "$new_system" || true
                ;;

              boot)
                cd "$flake"
                run_check

                sudo nixos-rebuild boot \
                  --flake "$flake#$host" \
                  --log-format internal-json 2>&1 \
                  | nom --json
                ;;

              rollback)
                sudo nixos-rebuild switch --rollback
                ;;

              update)
                require_clean_tree

                cp flake.lock flake.lock.before-update

                if nix flake update && nix flake check --show-trace; then
                  rm -f flake.lock.before-update

                  echo
                  echo "Update succeeded."
                  echo "Review with: git diff flake.lock"
                  echo "Then apply with: nixosctl test"
                else
                  echo
                  echo "Update or validation failed; restoring previous lock file."
                  mv flake.lock.before-update flake.lock
                  exit 1
                fi
                ;;

              update-input)
                input="''${2:-}"

                if [ -z "$input" ]; then
                  echo "Usage: nixosctl update-input <input-name>"
                  exit 1
                fi

                require_clean_tree

                cp flake.lock flake.lock.before-update

                if nix flake update "$input" && nix flake check --show-trace; then
                  rm -f flake.lock.before-update
                  echo "Updated input: $input"
                else
                  mv flake.lock.before-update flake.lock
                  echo "Update failed; previous lock file restored."
                  exit 1
                fi
                ;;

              fmt)
                cd "$flake"
                nix fmt
                ;;

              check)
                run_check
                ;;

              diff)
                current=$(readlink -f /run/current-system)
                candidate=$(nix build --no-link --print-out-paths --no-write-lock-file \
                  "$flake#nixosConfigurations.$host.config.system.build.toplevel")

                nvd diff "$current" "$candidate"
                ;;

              generations)
                sudo nix-env \
                  --list-generations \
                  --profile /nix/var/nix/profiles/system
                ;;

              logs)
                journalctl \
                  --boot \
                  --priority=warning \
                  --no-pager
                ;;

              failed)
                systemctl --failed
                ;;

              doctor)
                cd "$flake"

                echo "== Git status =="
                git status --short

                echo
                echo "== Flake metadata =="
                nix flake metadata --no-write-lock-file

                echo
                echo "== Flake check =="
                nix flake check --show-trace

                echo
                echo "== Root filesystem =="
                df -h /

                echo
                echo "== Boot filesystem =="
                df -h /boot || true

                echo
                echo "== Failed systemd units =="
                systemctl --failed || true

                echo
                echo "== High-priority journal messages =="
                journalctl \
                  --boot \
                  --priority=err \
                  --no-pager \
                  --lines=100 || true

                echo
                echo "== Nix store verify =="
                sudo nix store verify --all --no-trust || true
                ;;

              gc)
                sudo nix-collect-garbage --delete-older-than 14d
                nix-collect-garbage --delete-older-than 14d
                ;;

              optimise)
                sudo nix store optimise
                ;;

              *)
                cat <<'EOF'
      Usage:
        nixosctl backup-init | backup | backup-list | backup-check
        nixosctl backup-restore <latest|snapshot-id>
        nixosctl build
        nixosctl test
        nixosctl switch
        nixosctl boot
        nixosctl rollback
        nixosctl update
        nixosctl update-input <input-name>
        nixosctl fmt
        nixosctl check
        nixosctl diff
        nixosctl generations
        nixosctl logs
        nixosctl failed
        nixosctl doctor
        nixosctl gc
        nixosctl optimise
      EOF
                exit 1
                ;;
            esac
    '';
  };
in
{
  options.my.services.scripts = {
    enable = lib.mkEnableOption "local NixOS administration helper";

    flakeDirectory = lib.mkOption {
      type = lib.types.str;
      default = config.my.paths.repository;
      description = "Directory containing the NixOS flake.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      nixosctl
    ];
  };
}
