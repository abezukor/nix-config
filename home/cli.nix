{
  pkgs,
  pkgs-unstable,
  config,
  user ? null,
  homeDirectory ? null,
  ...
}:
let
  username = if user != null then user else "abe";
  homeDir = if homeDirectory != null then homeDirectory else "/home/${username}";
in
{
  nixpkgs.config.allowUnfree = true;

  nix = {
    package = pkgs.nix;
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  home = {
    packages = with pkgs; [
      zsh
      eza
      nixd
      nixfmt
      tmux
      bat
      eza
      tio
      xxd
      usbutils
      pkgs-unstable.kache
      # All my terminal emulators support images, let be display them
      timg
    ];

    username = username;
    homeDirectory = homeDir;

    sessionVariables = {
      RUSTC_WRAPPER = "${pkgs-unstable.kache}/bin/kache";
    };

    # Cargo computes a separate cache path for every workspace, including new
    # worktrees created by tools. Final artifacts stay in the workspace target/.
    file.".cargo/config.toml".text = ''
      [build]
      build-dir = "${config.home.homeDirectory}/.cache/cargo-build/{workspace-path-hash}"
      rustc-wrapper = "${pkgs-unstable.kache}/bin/kache"
    '';

    # You do not need to change this if you're reading this in the future.
    # Don't ever change this after the first build.  Don't ask questions.
    stateVersion = "25.05";
  };

  xdg.configFile."kache/config.toml".text = ''
    [cache]
    local_store = "${config.home.homeDirectory}/.cache/kache"
    local_max_size = "300GB"
  '';

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    enableZshIntegration = true;
    enableNushellIntegration = false;
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion = {
      enable = true;
      strategy = [ "completion" ];
    };
    syntaxHighlighting.enable = true;

    shellAliases = {
      rsyncf = "rsync -zhPLa";
      # Nix Aliases
      nfu = "sudo nixos-rebuild --flake ~/abe-nix/system switch";
      hmfu = "home-manager switch --flake ~/.config/home-manager#$(hostname)-$USER";
      cat = "bat";
      ls = "eza -lh";
      nix-shell = "nix-shell --run $SHELL";
      aws = "aws --no-cli-pager";
    };
    history.size = 10000;

    oh-my-zsh = {
      enable = true;
      plugins = [ "git" ];
      theme = "agnoster";
    };
  };

  programs.nushell = {
    enable = false;
    shellAliases = {
      rsyncf = "rsync -zhPLa";
      nfu = "sudo nixos-rebuild --flake /etc/nixos switch";
      cat = "bat";
    };
    extraConfig = ''
      def hmfu [] { home-manager switch --flake $"($env.HOME)/.config/home-manager#(hostname)-($env.USER)" }

      # Parse AWS credentials from text and set environment variables
      def --env aws-creds [...text: string] {
        let input = ($text | str join " ")
        let lines = ($input | lines | where {|it| ($it | str starts-with "aws_") and ($it | str contains "=")})

        for line in $lines {
          let parts = ($line | split row "=")
          if ($parts | length) >= 2 {
            let key = ($parts | get 0 | str trim)
            let value = ($parts | get 1 | str trim)

            if $key == "aws_access_key_id" {
              $env.AWS_ACCESS_KEY_ID = $value
            } else if $key == "aws_secret_access_key" {
              $env.AWS_SECRET_ACCESS_KEY = $value
            } else if $key == "aws_session_token" {
              $env.AWS_SESSION_TOKEN = $value
            }
          }
        }

        print "AWS credentials set"
        if "AWS_ACCESS_KEY_ID" in $env {
          print $"AWS_ACCESS_KEY_ID: ($env.AWS_ACCESS_KEY_ID)"
        }
      }

      $env.config.show_banner = false
      $env.config.completions.external.enable = true
      $env.config.completions.algorithm = "fuzzy"
    '';
  };

  programs.starship = {
    enable = config.programs.nushell.enable;
    enableNushellIntegration = true;
    settings = {
      git_branch.format = "[$symbol$branch]($style) ";
      git_status.format = "[$all_status$ahead_behind]($style) ";
    };
  };

  programs.htop = {
    enable = true;
    settings = {
      hide_kernel_threads = true;
      hide_userland_threads = true;
      tree_view = true;
      fields = with config.lib.htop.fields; [
        PID
        USER
        PRIORITY
        NICE
        M_SIZE
        M_RESIDENT
        M_SHARE
        STATE
        PERCENT_CPU
        PERCENT_MEM
        TIME
        STARTTIME
        COMM
      ];
    };
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "Abraham Zukor";
      push.autoSetupRemote = true;
    };
  };

  programs.mergiraf = {
    enable = true;
    enableGitIntegration = true;
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        ForwardAgent = true;
        AddKeysToAgent = "yes";
        ServerAliveInterval = 3;
        HashKnownHosts = false;
        # Reuse a single TCP connection per host so slow (~10s) auth only
        # happens once; later sessions ride the existing master.
        ControlMaster = "auto";
        ControlPath = "/tmp/ssh-%C";
        ControlPersist = "10m";
      };
    };
  };
  services.ssh-agent.enable = true;

  programs.atuin = {
    enable = true;
  };
}
