{
  description = "dvd-rip: rip from a dvd";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
  };

  outputs = { self, nixpkgs } @ inputs:
  
  let
    inherit (self) outputs;
    system = "x86_64-linux";

    pkgs = import nixpkgs {
      inherit system;
      # Do not apply the global makemkv overlay here; we'll create a
      # local makemkv derivation below so we don't mutate nixpkgs' package
      # set globally. This keeps changes isolated to this flake.
      overlays = [];
      config = {
        allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [
          "makemkv"
        ];
      };
    };

    pythonEnv = pkgs.python3.withPackages (ps: with ps; [
      # Add your Python packages here
      parse
      #requests
      #dependency-injector
      #numpy
      # e.g., if you use a requirements.txt file, you can manage packages using standard practices
      # like pip or poetry within the Nix shell once base python is available
    ]);

  in {
    devShells.${system}.default = pkgs.mkShell {
      # Define the packages available in the development shell
      buildInputs = with pkgs; [
        pythonEnv
        libdvdcss
        lsscsi
        lsdvd
        dvdbackup
        ddrescue
        makemkv
        mkvtoolnix-cli
      ];

      packages = [
      ];

      # Environment variables and commands that should run when entering the shell
      shellHook = ''
        echo "use rip to rip from the dvd"
      '';

    };

  };
}
