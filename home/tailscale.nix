{
  ...
}:
{
  programs.zsh.shellAliases = {
    tailscale = "sudo tailscale";
  };
  services.tailscale-systray.enable = true;
  # Keep the restart behavior the module's unit doesn't set.
  systemd.user.services.tailscale-systray.Service = {
    Restart = "on-failure";
    RestartSec = 3;
  };
}
