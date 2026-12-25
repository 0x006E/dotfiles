# Returns a list of nixpkgs overlays. Consumed by:
#   - modules/desktop/extra.nix   -> nixpkgs.overlays
#   - flake.nix                   -> standalone pkgs for the CI packages matrix
{ inputs }:
[
  inputs.niri.overlays.niri
  inputs.nix-vscode-extensions.overlays.default

  # Custom packages from pkgs/ (boomaga, vim plugins).
  (_final: prev: import ../pkgs { pkgs = prev; })

  # Targeted fixes and additions on top of nixpkgs.
  (final: prev: {
    vimPlugins = prev.vimPlugins // import ../pkgs/vimPlugins { pkgs = final; };
    mpv = prev.mpv.override {
      scripts = [ final.mpvScripts.mpris ];
    };

    # udiskie 2.7.0's pytest suite fails on Python 3.14:
    # TestPasswordCache::test_is_valid reads the build sandbox's real
    # process keyring, whose bytes aren't a multiple of the array item
    # size (upstream test bug, unfixed in nixpkgs as of 2026-10-22).
    # Drop this override once nixpkgs ships a fixed udiskie.
    udiskie = prev.udiskie.overridePythonAttrs (_old: {
      doCheck = false;
    });

    # gtksourceview4 4.8.4's checkPhase runs test-search-context, which
    # needs an X display; in the sandbox it aborts (SIGABRT, "cannot open
    # display :99") and takes the whole toplevel build down. Upstream
    # nixpkgs bug; re-enable once the test is made headless.
    gtksourceview4 = prev.gtksourceview4.overrideAttrs (_old: {
      doCheck = false;
    });

    # nixd 2.9.4 calls llvm::cl::ParseCommandLineOptions with a const char*
    # as the 5th argument (EnvVar); LLVM 22+ changed that parameter to
    # vfs::FileSystem*, breaking compilation. Build nixd against LLVM 21.
    # Drop this override once nixd supports LLVM 22+.
    nixd = prev.nixd.override {
      llvmPackages = prev.llvmPackages_21;
    };

    # sumneko.lua 4.0.1 replaced the unconditional `chmod 777` with a
    # permission-preserving check, so nix-vscode-extensions' remove-chmod
    # patch no longer applies ("Hunk #1 FAILED at 193"). Drop it.
    vscode-marketplace = prev.vscode-marketplace // {
      sumneko = prev.vscode-marketplace.sumneko // {
        lua = prev.vscode-marketplace.sumneko.lua.overrideAttrs (_old: {
          patches = [ ];
        });
      };
    };
  })
]
