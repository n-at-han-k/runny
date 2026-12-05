{
  description = "mruby built via Nix (GitHub fetch + build_config skeleton)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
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
            version = "3.4.0-unstable";

            src = pkgs.fetchFromGitHub {
              owner = "mruby";
              repo = "mruby";
              rev = "master"; # or a tag/commit
              hash = "sha256-REPLACE_ME="; # fill via nix build error
              fetchSubmodules = true; # important (prism)
            };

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
              cat > build_config/nix.rb <<'EOF'
              MRuby::Build.new do |conf|
                # Nix skeleton build config
                conf.toolchain
                conf.gembox 'default'
                conf.enable_test
                # conf.cc { |cc| cc.flags << '-O2' }
              end
              EOF
            '';

            buildPhase = ''
              runHook preBuild
              export MRUBY_CONFIG=nix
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
              description = "mruby (lightweight Ruby) built via Nix with skeleton build_config";
              homepage = "https://mruby.org";
              license = licenses.mit;
              platforms = platforms.unix;
            };
          };

          default = self.packages.${system}.mruby;
        });
    };
}
