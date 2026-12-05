{
  description = "mruby built via Nix (git+https input with submodules + build_config skeleton)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  inputs.mruby-src = {
    url = "git+https://github.com/mruby/mruby?ref=refs/tags/3.4.0&submodules=1";
    flake = false;
  };

  outputs = { self, nixpkgs, mruby-src }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);
    in {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in {
          mruby = pkgs.stdenv.mkDerivation {
            pname = "mruby";
            version = "3.4.0";

            src = pkgs.lib.cleanSource mruby-src;

            nativeBuildInputs = with pkgs; [
              ruby
              rake
              bison
              gperf
              git
              pkg-config
            ];

            postUnpack = ''
              chmod -R u+w "$sourceRoot"
            '';

            postPatch = ''
              # Copy real scaffold files from the flake repo into the fetched mruby source
              cp ${./build_config/nix.rb} build_config/nix.rb
              mkdir -p mrbgems/mruby-hello
              cp -r ${./mrbgems/mruby-hello}/. mrbgems/mruby-hello/
            '';

            buildPhase = ''
              runHook preBuild
              export MRUBY_CONFIG=nix
              export LD="$CC"
              export HOME="$TMPDIR"
              rake -j"$NIX_BUILD_CORES"
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              mkdir -p "$out"

              if [ -d include ]; then
                cp -r include "$out/include"
              fi
              if [ -d build/host/lib ]; then
                mkdir -p "$out/lib"
                cp -a build/host/lib/. "$out/lib/"
              fi
              if [ -d build/host/bin ]; then
                mkdir -p "$out/bin"
                cp -a build/host/bin/. "$out/bin/"
              fi
              if [ -d bin ]; then
                mkdir -p "$out/bin"
                cp -an bin/. "$out/bin/" 2>/dev/null || true
              fi

              runHook postInstall
            '';

            meta = with pkgs.lib; {
              description = "mruby (lightweight Ruby) built via Nix with scaffolded build_config and mrbgem";
              homepage = "https://mruby.org";
              license = licenses.mit;
              platforms = platforms.unix;
            };
          };

          default = self.packages.${system}.mruby;
        });
    };
}
