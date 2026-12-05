{
  description = "runny";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils, go-mruby-pure }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        #packages = {
        #  default = mruby;
        #  mruby = mruby;
        #};

        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            gcc
            pkg-config
            ruby
            mruby
          ];

          shellHook = /* bash */ ''
            echo "welcome to the show"
          '';
        };
      }
    );
}
