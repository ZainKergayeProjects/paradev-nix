{
  description = "Paradev desktop app packaged from its official Linux AppImage";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      codex = pkgs.stdenvNoCC.mkDerivation {
        pname = "codex";
        version = "0.160.0";

        src = pkgs.fetchurl {
          url = "https://github.com/openai/codex/releases/download/rust-v0.160.0/codex-x86_64-unknown-linux-musl.tar.gz";
          hash = "sha256-MGhlQX1O56kneFhSkQpSf0Hh4Vmt05CsWuOsy2fUShM=";
        };
        codeModeHostSrc = pkgs.fetchurl {
          url = "https://github.com/openai/codex/releases/download/rust-v0.160.0/codex-code-mode-host-x86_64-unknown-linux-musl.tar.gz";
          hash = "sha256-rGzWKI8OOfRqM+uhz9N3EWUfFPM9vHPWobgutF4DjKw=";
        };

        dontUnpack = true;
        nativeBuildInputs = [ pkgs.makeWrapper ];
        installPhase = ''
          tar -xzf "$src"
          tar -xzf "$codeModeHostSrc"
          install -Dm755 codex-x86_64-unknown-linux-musl "$out/bin/codex-real"
          install -Dm755 codex-code-mode-host-x86_64-unknown-linux-musl \
            "$out/bin/codex-code-mode-host"
          makeWrapper "$out/bin/codex-real" "$out/bin/codex" \
            --add-flags "--config features.code_mode_host=true"
        '';

        meta = with pkgs.lib; {
          description = "OpenAI Codex CLI";
          homepage = "https://github.com/openai/codex";
          license = licenses.asl20;
          platforms = [ "x86_64-linux" ];
          mainProgram = "codex";
        };
      };
    in
    {
      packages.${system} = rec {
        paradev = pkgs.appimageTools.wrapType2 rec {
          pname = "paradev";
          version = "2.0.5";

          src = pkgs.fetchurl {
            url = "https://github.com/ParadevAI/Paradev/releases/download/desktop-v${version}/superset-${version}-x86_64.AppImage";
            hash = "sha256:a7d40727a7fda81bf09245b2c3118618df35c912e402ba492033e4dce552dca5";
          };

          extraPkgs = pkgs: with pkgs; [
            bubblewrap
            gh
            libsecret
            codex
          ];

          meta = with pkgs.lib; {
            description = "Desktop workspace for running coding agents in parallel";
            homepage = "https://github.com/ParadevAI/Paradev";
            license = licenses.mit;
            platforms = [ "x86_64-linux" ];
            mainProgram = "paradev";
          };
        };

        default = paradev;
        inherit codex;
      };
    };
}
