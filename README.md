# gta-vi-nix

Nix packages for the compatibility layers that run the Xbox Series release of
GTA VI on Linux through Proton. Each one wraps the upstream prebuilt release
and its own `linux/` scripts, and adds a menu entry, an icon and a first-launch
prompt for the game folder.

| Package | Upstream |
| --- | --- |
| `larp` | [LarpCity](https://github.com/larpcity/larp) |
| `vodka` | [VODKA](https://github.com/skuza-oss/vodka) |

No package ships game files: you point the launcher at your own copy.

## Usage

Try a package without installing it:

```bash
nix run github:clement-songis/gta-vi-nix#vodka
```

In a flake:

```nix
{
  inputs.gta-vi-nix = {
    url = "github:clement-songis/gta-vi-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

Then either install `inputs.gta-vi-nix.packages.${system}.vodka`, or apply
`inputs.gta-vi-nix.overlays.default` and use `pkgs.vodka`. With the overlay the
packages are built by your own nixpkgs, which must allow them as unfree: the
releases bundle or fetch proprietary runtime DLLs.

You need x86-64 Linux and a GE-Proton or Proton Experimental install where
Steam keeps its compatibility tools. The scripts pick the newest GE-Proton;
set `PROTONPATH` to choose another. The dialogs use KDE's `kdialog`, which the
packages bring along.

## What each package installs

| | `larp` | `vodka` |
| --- | --- | --- |
| Menu entry and launcher | `larp` | `vodka` |
| Upstream `run.sh` | `larp-run` | `vodka-run` |
| Upstream `setup.sh` | `larp-setup` | `vodka-setup` |
| Settings | `~/.config/larp/linux.env` | `~/.config/vodka/linux.env` |
| Saves and Proton prefix | `~/.local/share/larp` | `~/.local/share/vodka` |
| Cache | `~/.cache/larp` | `~/.cache/vodka` |
| Launcher log | `~/.local/state/larp/launcher.log` | `~/.local/state/vodka/launcher.log` |

The launcher asks for the game folder on the first launch and saves it as
`LARP_GAME_EXE` in the settings file. Bash sources that file, so it also takes
any variable the upstream scripts read (`PROTONPATH`, `LARP_FRAME_RATE`, …).

### vodka

- Upstream's `run.sh` reads its settings from the environment only. The
  `vodka-run` and `vodka-setup` wrappers source `~/.config/vodka/linux.env`
  first.
- The package carries Microsoft's `d3dcompiler_47.dll`, downloaded from
  Microsoft when the package is built. It is the file
  `linux/setup.sh --install-compiler` would put beside `vodka.exe`, and it
  comes under the Windows SDK license.
- The package carries AMD's FSR loader and upscaler DLLs, the pair
  `scripts/get-runtimes.ps1` installs on Windows. `LARP_FSR_PATH` points to
  them unless you set it yourself.

## Adding a project

Create `pkgs/<name>/package.nix` as a `callPackage` function. The flake exposes
every folder under `pkgs/` that has one, as `packages.x86_64-linux.<name>` and
in the overlay.

[lib/title-launcher.sh](lib/title-launcher.sh) is the desktop entry point the
packages share. A package installs it under its own name and sets the
`LAUNCHER_*` variables in the wrapper: window title, settings folder, prefix
folder and the command to run.

## Updating a package

```bash
nix run nixpkgs#nix-update -- --flake vodka
```

This bumps `version` and the hash of the release. For `vodka`, also compare the
compiler and FSR hashes in the package with the new release's `linux/setup.sh`
and `scripts/get-runtimes.ps1`.
