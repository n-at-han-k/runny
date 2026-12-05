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
              mkdir -p mrbgems/mruby-chronic
              cp -r ${./mrbgems/mruby-chronic}/. mrbgems/mruby-chronic/
              mkdir -p mrbgems/mruby-regexp-pcre
              cp -r ${./mrbgems/mruby-regexp-pcre}/. mrbgems/mruby-regexp-pcre/
              chmod -R u+w mrbgems/mruby-runny mrbgems/mruby-chronic mrbgems/mruby-regexp-pcre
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
          runny-cron = pkgs.runCommand "runny-cron-check" { } ''
            "${mrubyPkg}/bin/mruby" -e '
              # Bun.cron.parse-like
              t = Runny.cron.parse("*/15 * * * *", Time.local(2026, 1, 1, 0, 0, 0))
              raise "parse failed" unless t
              raise "minute wrong: #{t.min}" unless t.min == 15
              raise "hour wrong: #{t.hour}" unless t.hour == 0

              # schedule a job (Bun.cron-like)
              ran = 0
              job = Runny.cron("* * * * *") { ran += 1 }
              raise "no job" unless job
              raise "wrong cron" unless job.cron == "* * * * *"
              raise "should be running" unless job.running?
              job.stop
              raise "should be stopped" if job.running?

              # tick fires when due
              job2 = Runny.cron("* * * * *") { ran += 10 }
              # force due by setting next_fire_at via fire path: tick with future time
              due = job2.next_fire_at
              raise "no next_fire_at" unless due
              job2.tick(due)
              raise "did not fire" unless ran == 10

              # natural language via Chronic
              parsed = Chronic.parse("tomorrow at 5pm")
              raise "Chronic.parse failed" unless parsed

              # schedule natural language (one-shot)
              nran = 0
              njob = Runny.cron("tomorrow at noon") { nran += 1 }
              raise "natural job missing" unless njob
              raise "natural next missing" unless njob.next_fire_at

              puts "ok"
            ' > "$TMPDIR/out.txt"
            grep -q "ok" "$TMPDIR/out.txt"
            touch "$out"
          '';
        });

      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in {
          default = pkgs.mkShell {
            packages = with pkgs; [
              ruby
              rake
              bison
              gperf
              git
              pkg-config
              ascii-image-converter
            ];
          };
        });
    };
}
