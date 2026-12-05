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
            pname = "runny-mruby";
            version = "0.0.0-scaffold";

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
              cp ${./build_config/runny.rb} build_config/runny.rb
              mkdir -p mrbgems/mruby-runny
              cp -r ${./mrbgems/mruby-runny}/. mrbgems/mruby-runny/
            '';

            buildPhase = ''
              runHook preBuild
              export MRUBY_CONFIG=runny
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
              description = "Runny (custom mruby) built via Nix with scaffolded Runny APIs";
              homepage = "https://example.invalid/runny";
              license = licenses.mit;
              platforms = platforms.unix;
            };
          };

          default = self.packages.${system}.mruby;
        });

      checks = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          mrubyPkg = self.packages.${system}.mruby;
        in {
          runny-version = pkgs.runCommand "runny-version-check" { } ''
            "${mrubyPkg}/bin/mruby" -e 'raise "bad version" unless Runny::VERSION == "0.0.0-scaffold"'
            touch "$out"
          '';
          runny-serve-stub = pkgs.runCommand "runny-serve-stub-check" { } ''
            output="$("${mrubyPkg}/bin/mruby" -e 'Runny.serve(port: 1234) { :ok }')"
            echo "$output" | grep -q "Runny.serve] scaffold" || (echo "unexpected output: $output" >&2; exit 1)
            touch "$out"
          '';
        });
    };
}
