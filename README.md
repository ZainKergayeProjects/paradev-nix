# Paradev Nix package

This flake builds Paradev 2.0.12 from its upstream source release for Linux
x86_64. Linux support is experimental upstream.

```console
nix build path:.
nix run path:.
```

Use the explicit `path:.` flake reference in this SHA-256 Git repository.
Some Nix releases use a libgit2 version that cannot read SHA-256 Git object
formats and otherwise try to load the checkout as `git+file:`.

Or add it to a flake input and install `packages.x86_64-linux.paradev`.
The installed executable is `paradev`, with a desktop launcher, icons, and
`paradev://` / `superset://` URL handlers.

The build fetches dependencies using upstream's frozen Bun lockfile and a
fixed-output cache. Application compilation and native-module rebuilds run
offline in the Nix sandbox. The Electron version comes from the pinned
nixpkgs input; the native modules are rebuilt against its matching headers.
Self-updates are disabled; update this package through Nix.
Install checks load the packaged native modules and exercise the bundled
Paradev CLI and `pdev` helper.

Electron, Codex 0.174.0, and the pinned `pdev` helper use upstream binaries;
the Paradev application and bundled Paradev CLI are compiled from source.
Codex includes its matching `codex-code-mode-host` and enables
`features.code_mode_host=true`. Run it separately with `nix run .#codex`.

The runtime includes Git, GitHub CLI (`gh`), OpenSSH, Bubblewrap, process
utilities, ripgrep, tar/gzip, notification audio players, and native keyboard
and GTK3 tray libraries.

## Headless hosts on NixOS

Paradev's [standalone host](https://docs.paradev.com/cli/host-server) runs
without Electron, X11, or a desktop session. This flake exposes it as
`packages.x86_64-linux.paradev-cli` (`nix run .#paradev-cli -- --help`).
It builds the CLI, host server, and terminal daemon from source and rebuilds
native addons for the pinned Node 22 runtime. Agent CLIs are optional.

Add this flake as an input named `paradev`, then include its module in each
machine's `nixosSystem.modules`:

```nix
modules = [
  paradev.nixosModules.default
  ({ pkgs, ... }: {
    services.paradev = {
      enable = true;
      environmentFile = "/run/secrets/paradev.env";
      organization = "your-org"; # ID, slug, or name
      extraPackages = [
        paradev.packages.${pkgs.stdenv.hostPlatform.system}.codex
        pkgs.nodejs
      ];
    };
  })
];
```

Provision `/run/secrets/paradev.env` through your secret manager, or use a
persistent root-readable file such as `/etc/paradev/host.env` instead. Its
contents are systemd environment-file assignments:

```ini
SUPERSET_API_KEY=sk_live_replace_me
# Optional, for private GitHub repositories:
GH_TOKEN=replace_me
```

Keep the filename a quoted string in Nix; do not put the key or a secret
file path literal in the configuration. API keys come from Paradev's
Settings → API Keys. An organization is required when the key can access
more than one. Agent-provider credentials can be supplied in the same file
or configured as the service user. See [headless authentication and remote
access](https://docs.paradev.com/remote-access).

The service starts at boot as `paradev:paradev`, with home `/var/lib/paradev`
and state in `/var/lib/paradev/.paradev`. Repositories and agent settings
persist there. Set `user`, `group`, `dataDir`, and `createUser = false` to
use an existing account. Run management commands as that account with the
same home, organization, and authentication as the service.

```console
sudo nixos-rebuild switch --flake .#your-host
systemctl status paradev
journalctl -u paradev -f
```

The host listens only on loopback (an automatic port, or `services.paradev.port`)
and connects out to the Paradev relay; the module opens no firewall ports.
Remote access requires Paradev's paid plan. See [Bring Your Own
Cloud](https://docs.paradev.com/bring-your-own-cloud).

The unit uses foreground `paradev start`, `Restart=on-failure`, and upstream's
required `KillMode=process`: host restarts preserve terminals and agents.
Stopping the unit leaves those terminal processes running; to end them too,
stop the unit first, then run `paradev stop --terminals` as the same account
with its authentication. Self-updates stay off; deploy updates with Nix.

Run `nix flake check` to verify the module configurations and build/test the
standalone host. The runtime checks exercise SQLite, filesystem-watcher
loading, a real PTY spawn, and host/chat database startup in a temporary home
with fake credentials. Relay registration still requires your API key.

## Continuous integration

Two GitHub Actions workflows run on pull requests, pushes to `main`/`master`,
and manual dispatch:

- **Build** discovers and builds every `packages.x86_64-linux` output,
  including the desktop app, standalone host, and Codex.
- **Tests** runs `nix flake check`, covering module configurations and the
  headless native-addon, terminal, migration, and startup checks.

Both use pinned action commits and the `zain-system-cache` Cachix cache, matching
[nixosdotfiles](https://github.com/ZainKergaye/nixosdotfiles/blob/master/.github/workflows/build-pr.yml).
Set the repository secret `CACHIX_AUTH_TOKEN` to allow uploads on pushes and
manual runs. Pull requests only download cached builds and receive no Cachix
token. No Paradev API key is needed for CI.

Builds run one Nix job at a time to limit memory and disk usage on hosted
runners. The workflows use explicit `path:.` flake references because Nix's
Git fetcher does not support this repository's SHA-256 object format. When
working in a SHA-256 checkout, use `nix build path:.#paradev` and
`nix flake check path:.` for the same reason.
