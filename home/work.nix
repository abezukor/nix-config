{ pkgs, pkgs-unstable, ... }:
let
  slack = pkgs-unstable.slack;
in
{
  home = {
    packages = with pkgs; [
      slack
      bitwarden-desktop
      # For remote desktop (e.g macmatic)
      kdePackages.krdc
    ];

    file = {
      ".config/mdk/mdk.json" = {
        text = ''
          {
              "options": [
                  "--tmpfs",
                  "/tmp:rw,nosuid,nodev,exec,size=64g,mode=777"
              ],
              "environment": [
                  "ZDOTDIR=/home/maticd/mdk_shared/zshdotdir"
              ],
              "volumes": [
                  "/var/cache/home/maticd/.cache:/home/maticd/.cache",
                  "/var/cache/bazel_output_user_root:/var/cache/bazel_output_user_root",
                  "~/.bazelrc:/home/maticd/.bazelrc",
                  "~/mdk_shared:/home/maticd/mdk_shared",
                  "~/.ssh:/home/maticd/.ssh",
                  "~/.t3/worktrees/matic:/home/maticd/t3-matic-worktrees"
              ]
          }
        '';
      };
      ".bazelrc" = {
        text = ''
          startup --output_user_root=/var/cache/bazel_output_user_root
        '';
      };
    };

    sessionVariables = {
      ABE_HOME_BOT = "matic-07m-acwz7n";
      ABE_BOT = "matic-3c-4ptvv";
    };

    # You do not need to change this if you're reading this in the future.
    # Don't ever change this after the first build.  Don't ask questions.
    stateVersion = "25.05";
  };
  nixpkgs.config.allowUnfree = true;

  # Start Slack on login (KDE honors XDG autostart entries).
  xdg.autostart = {
    enable = true;
    entries = [ "${slack}/share/applications/slack.desktop" ];
  };

  programs.git.settings.user.email = "abe@maticrobots.com";

  programs.ssh.settings = {
    "*" = {
      User = "abe";
      StrictHostKeyChecking = "no";
    };
    "matic-* fuji-*" = {
      User = "root";
    };
    "zeus ci* bigloo" = {
      User = "admin";
    };
  };

  programs.zsh = {
    initContent = ''
      mdk_deploy() {
        docker exec -it mdk_home_abe_matic bash -c "cd rust && cargo run --release -p deploy -- $@"
      }
      rcm_ssh() {
        IFACE="''${1}"
        shift
        ssh "root@fe80::1%matic_''${IFACE}" "$@"
      }
      dd_ssh() {
        pushd ~/matic/rust
        cargo run --release --example=debug_conn_v3 -- fuji ssh -- "$@"
        popd
      }
      aws_profile() {
        AWS_PROFILE="$1"
        if [[ -n $AWS_PROFILE ]]; then
          export AWS_PROFILE
        else
          echo "Valid profiles MaticianAdmin|BotData|MaticianEngineering|MaticianRO|MaticianProductionAdmin|MaticianProductionRO|MaticianTestingAdmin|MaticianTestingRO"
          false
        fi
      }
    '';
    shellAliases = {
      mdke = "docker exec -it mdk_home_abe_matic";
      mdk_bzl = "docker exec -it mdk_home_abe_matic ./tools/bazel";
      mdk_bzl_bot = "docker exec -it mdk_home_abe_matic ./tools/bazel build -c opt --config=jetson_orin";
    };
  };
}
