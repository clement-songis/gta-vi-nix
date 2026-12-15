# gta-vi-nix

Nix packages for the compatibility layers that run the Xbox Series release of
GTA VI on Linux through Proton. Each one wraps the upstream prebuilt release
and its own `linux/` scripts, and adds a menu entry, an icon and a first-launch
prompt for the game folder.

| Package | Upstream | What it is |
| --- | --- | --- |
| `larp` | [LarpCity](https://github.com/larpcity/larp) | Compatibility layer that runs the Xbox Series release of Grand Theft Auto VI (GTA 6) |
| `vodka` | [VODKA](https://github.com/skuza-oss/vodka) | Fork of LarpCity focused on frame rate and VRAM stability |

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

Then use the modules below, install `inputs.gta-vi-nix.packages.${system}.vodka`,
or apply `inputs.gta-vi-nix.overlays.default` and use `pkgs.vodka`. The modules
and the overlay build the packages with your own nixpkgs, which must allow them
as unfree: the releases bundle or fetch proprietary runtime DLLs.

You need x86-64 Linux and a GE-Proton or Proton Experimental install where
Steam keeps its compatibility tools. The scripts pick the newest GE-Proton;
set `PROTONPATH` to choose another. The dialogs use KDE's `kdialog`, which the
packages bring along.

## Modules

`nixosModules.default` and `homeManagerModules.default` declare the same
options, under `programs.larp` and `programs.vodka`. The first installs for
every user, the second for one.

```nix
{
  imports = [ inputs.gta-vi-nix.nixosModules.default ];

  programs.vodka = {
    enable = true;
    gameDir = "/mnt/games/title";
    args = [ "--console" "series-s" ];
    environment = {
      LARP_FRAME_RATE = 60;
      LARP_ULTRAWIDE = true;
    };
    bindings = {
      Sensitivity = 0.15;
      MoveUp = [ "W" "Up" ];
    };
    settings = {
      first_person_fov = 90;
      vignette = false;
    };
    ultrawide.fov_scale = 1.1;
  };
}
```

| Option | Effect |
| --- | --- |
| `enable` | Installs the package and its menu entry |
| `package` | The package the other options are applied to |
| `gameDir` | Folder of the game; unset, the menu entry asks for it once |
| `protonPath` | Proton install to run with |
| `args` | Arguments for `larp.exe run` or `vodka.exe run`, such as the console model |
| `environment` | Any variable of the launch scripts or the runtime, under its upstream name |
| `controls` (larp), `bindings` (vodka) | Keyboard and mouse settings, written to `controls.ini` or `bindings.ini` |
| `settings` | Settings of the in-game menu (F10), written into the game's `settings.ini` at each launch |
| `menu` (larp) | Start options of that menu, written into `menu_style.ini`: console model, look, budgets |
| `ultrawide` (vodka) | Options of the built-in ultrawide patches, installed as `uw-options.ini` |
| `finalPackage` | Read-only: the package with the options applied |

The modules do not list the variables or the keys: these options take
whatever upstream reads, and upstream documents them.

| | larp | vodka |
| --- | --- | --- |
| Runtime variables | [environment-variables.md](https://github.com/larpcity/larp/blob/main/docs/environment-variables.md) | [README.md](https://github.com/skuza-oss/vodka/blob/main/README.md) |
| Launch script variables | [linux.md](https://github.com/larpcity/larp/blob/main/docs/linux.md), [config.example.env](https://github.com/larpcity/larp/blob/main/linux/config.example.env) | [linux/README.md](https://github.com/skuza-oss/vodka/blob/main/linux/README.md) |
| `run` arguments | [environment-variables.md](https://github.com/larpcity/larp/blob/main/docs/environment-variables.md) | [README.md](https://github.com/skuza-oss/vodka/blob/main/README.md#command-line) |
| Keyboard and mouse keys | [controls-and-input.md](https://github.com/larpcity/larp/blob/main/docs/controls-and-input.md), [controls.example.ini](https://github.com/larpcity/larp/blob/main/docs/controls.example.ini) | [README.md](https://github.com/skuza-oss/vodka/blob/main/README.md#native-pc-keyboard--mouse-controls), default file in [mnk.rs](https://github.com/skuza-oss/vodka/blob/main/crates/larp-hle/src/modules/gameinput/mnk.rs) |
| `settings` keys | [settings.rs](https://github.com/larpcity/larp/blob/main/crates/larp-game/src/settings.rs), [recommended-settings.md](https://github.com/larpcity/larp/blob/main/docs/recommended-settings.md) | [settings.rs](https://github.com/skuza-oss/vodka/blob/main/crates/larp-game/src/settings.rs), [README.md](https://github.com/skuza-oss/vodka/blob/main/README.md#post-processing--screen-effects) |
| `menu` keys | `menu_choices` in [run.rs](https://github.com/larpcity/larp/blob/main/apps/larp/src/run.rs) | |
| `ultrawide` keys | | [README.md](https://github.com/skuza-oss/vodka/blob/main/README.md#ultrawide-built-in-vi-ultrawide), template in [options.rs](https://github.com/skuza-oss/vodka/blob/main/crates/larp-ultrawide/src/options.rs) |

The option descriptions link to the same pages at the packaged version.

In `environment`, `true` and `false` become `1` and `0`. A variable set in the
calling shell wins over the module, which wins over
`~/.config/<name>/linux.env`. Where a variable and a `settings` key set the
same thing, the variable wins.

The game owns `settings.ini` and `menu_style.ini`, in
`~/.local/share/<name>/data/7952987A`, and its menu rewrites them. So
`settings` and `menu` are not whole files: at each launch their keys are set
in the game's file, the way the menu itself saves one, and everything else in
it stays. A key changed in the menu goes back to its declared value at the
next launch.

Limits:

- `controls` and `bindings` produce a read-only file, so changes made in the
  in-game menu to the keys are not saved. Leave the option empty to keep the
  game's own file.
- A `settings.ini` that does not exist yet is created with the declared keys
  alone. The game then skips the commented list of every key it writes on its
  own first start, and larp its panel of recommended settings.
- The data folder is found from the environment and from `environment`. One
  moved in `linux.env` is not followed.
- A file saved as UTF-16 is left as it is, with a message.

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
