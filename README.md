# Paradev Nix package

This flake packages the official Paradev Linux x86_64 AppImage.  Linux support
is experimental upstream.

Run it without installing:

```console
nix run .
```

Or add it to a flake input and install `packages.x86_64-linux.paradev`.

The installed executable is `paradev`. It includes OpenAI Codex CLI 0.160.0,
its matching `codex-code-mode-host`, and forces
`features.code_mode_host=true` so Code Mode can start its required companion
process. Its runtime also includes Bubblewrap and GitHub CLI (`gh`). The
standalone CLI is available as `nix run .#codex`.
