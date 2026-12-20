{
  description = "Google Photos Takeout extraction and EXIF merge environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };

      # Build the maintained Neo fork from source. Its release binaries are
      # Dart AOT executables, which become unusable when patchelf rewrites
      # them, so compiling with Nix's Dart SDK is the reliable option.
      gpth-neo = pkgs.buildDartApplication rec {
        pname = "gpth-neo";
        version = "6.4.4";

        src = pkgs.fetchFromGitHub {
          owner = "Xentraxx";
          repo = "GooglePhotosTakeoutHelper_Neo";
          tag = "v${version}";
          hash = "sha256-HrMEUvDl2kogqklqfFypSv3aDBMaRbqLspitnZA7dDo=";
        };

        pubspecLock = pkgs.lib.importJSON ./pubspec.lock.json;
        gitHashes.image = "sha256-Py5JRux0xXdRpSPabwb8xrgt1835sy8Xk31ml8pL1dA=";

        patches = [ ./0001-dispose-services-on-early-exit.patch ];

        dartEntryPoints = {
          "bin/gpth" = "bin/gpth.dart";
        };

        meta = {
          description = "Organizes Google Photos Takeout archives into a chronological folder structure";
          homepage = "https://github.com/Xentraxx/GooglePhotosTakeoutHelper_Neo";
          license = pkgs.lib.licenses.asl20;
          platforms = [ system ];
          mainProgram = "gpth";
          sourceProvenance = [ pkgs.lib.sourceTypes.source ];
        };
      };
    in
    {
      packages.${system} = {
        inherit gpth-neo;
        default = gpth-neo;
      };

      devShells.${system}.default = pkgs.mkShell {
        name = "google-photos-takeout-env";

        packages = with pkgs; [
          gpth-neo
          exiftool    # Required by gpth for non-JPEG metadata
          unzip       # Extract standard Takeout .zip archives
          p7zip       # Alternative extractor for large Zip64 archives (7z x)
          gnutar      # Extract Takeout .tgz / .tar archives
          jq          # Inspect or debug Takeout .json metadata files
          rsync       # Safely mirror verified backups to external drives or a NAS
          fdupes      # Optional: find and clean up duplicate media files
        ];

        shellHook = ''
          echo "Google Photos Takeout Flake environment ready."
          echo "Available tools: gpth, exiftool, 7z, tar, unzip, jq, rsync, fdupes"
        '';
      };
    };
}
