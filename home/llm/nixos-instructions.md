# Environment

This machine runs **NixOS**. Most tools are not installed globally on `PATH` — they are exposed through `nix-shell` or `nix run` instead.

## When a command is not found

Do not assume the tool is unavailable. Try:

- `nix-shell -p <pkg> --run '<cmd>'` — one-shot ephemeral shell
- `nix run nixpkgs#<pkg> -- <args>` — flakes equivalent

The user's NixOS / home-manager config lives in `~/abe-nix/`. If a tool should be permanently available, add it to the appropriate module there rather than installing it imperatively.

Never suggest `apt`, `brew`, `pip install --user`, or other non-Nix package managers to resolve missing commands on this system.

## Devshells

Prefer a project's own devshell over ad-hoc `nix-shell -p`. Before concluding a command is missing, check the project root for `flake.nix`, `shell.nix`, or `.envrc`.

If `.envrc` exists, the shell is cached by direnv — but the direnv hook does not fire in non-interactive shells, so run commands as:

- `direnv exec . <cmd>` — run inside the cached devshell
  - If working inside a worktree and you have not changed the nix flake, direnv exec inside the root worktree to avoid regenerating the devshell.
- `nix develop -c <cmd>` — if there is a `flake.nix` but no `.envrc`

Fall back to `nix-shell -p <pkg>` only when the tool does not belong to the project. If you find you need an ad-hoc devshell repeatedly, make a flake.nix and direnv in a subfolder of /tmp.

## Sandbox

Some commands fail inside the Bash sandbox for reasons unrelated to what they do. Run them outside it:

- `gh`: reads its token from the keyring, which the sandbox hides, so it fails with a false `HTTP 401`.
- `git fetch`/`push`/`pull` over ssh: ssh rejects `~/.ssh/config` with "Bad owner or permissions".
- `git rebase`/`checkout`/`switch` in repos that track files under `.claude/`: the sandbox keeps those read-only, so the checkout fails halfway and leaves a half-checked-out tree. If one already failed sandboxed, abort it and remove the untracked leftovers before rerunning.

# AWS
When AWS login is needed, try using the pre-configured AWS profiles. Let the user know if they need to run `aws sso login` to re-authenticate.
