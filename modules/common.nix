# Options shared by the NixOS and home-manager modules. `install` turns the
# configured packages into that module system's own way of installing them.
install:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    literalExpression
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    types
    ;

  configure = pkgs.callPackage ../lib/configure.nix { };

  # `yes` and `no` are how the file at hand spells a boolean. toJSON writes
  # 0.15 where toString pads it to 0.150000.
  toValueString =
    yes: no: value:
    if lib.isBool value then
      (if value then yes else no)
    else if lib.isFloat value then
      builtins.toJSON value
    else
      toString value;

  # Flat `key = value` lines, a list joined with commas.
  flatFormat =
    yes: no:
    pkgs.formats.keyValue {
      mkKeyValue = lib.generators.mkKeyValueDefault { mkValueString = toValueString yes no; } " = ";
      listToValue = lib.concatMapStringsSep ", " (toValueString yes no);
    };

  toWinePath = path: "Z:" + lib.replaceStrings [ "/" ] [ "\\" ] (toString path);

  # The title's ID: both layers keep its settings and saves in a folder of
  # that name.
  titleFolder = "7952987A";

  settingsDescription = name: docs: ''
    Settings of the in-game menu (F10), by key. Booleans become `on` and
    `off`.

    At each launch they are written into the game's own `settings.ini`, in
    `~/.local/share/${name}/data/${titleFolder}` unless
    {option}`programs.${name}.environment` moves the data folder. Its other
    keys and its comments stay as they are, and a change made in the menu to
    a key set here lasts until the next launch. A file that does not exist
    yet is created with these keys alone, without the commented list of
    every key the game writes on its own first start.

    ${docs}
  '';

  titles = {
    larp = rec {
      title = "LarpCity";
      summary = "the compatibility layer that runs the Xbox Series release of Grand Theft Auto VI (GTA 6) through Proton";
      source = "https://github.com/larpcity/larp/blob";
      environmentDocs = version: ''
        See the [variable reference](${source}/v${version}/docs/environment-variables.md)
        for the runtime, and the [Linux guide](${source}/release/linux-v${version}/docs/linux.md)
        with its [example file](${source}/release/linux-v${version}/linux/config.example.env)
        for the variables of the launch scripts.
      '';
      argsDocs = version: "[command reference](${source}/v${version}/docs/environment-variables.md)";
      argsVariable = "GTAVI_LARP_ARGS";
      # As linux/common.sh resolves it.
      dataDir = "\${LARP_LINUX_DATA:-\${LARP_HOME:-\${XDG_DATA_HOME:-$HOME/.local/share}/larp}}/data/${titleFolder}";
      bindings = {
        option = "controls";
        file = "controls.ini";
        variable = "LARP_CONTROLS_INI";
        # larp.exe opens this path itself, the launch scripts do not translate it.
        toValue = toWinePath;
        format = flatFormat "1" "0";
        docs = version: ''
          See the [controls guide](${source}/v${version}/docs/controls-and-input.md)
          and the [example file](${source}/v${version}/docs/controls.example.ini)
          for the keys.
        '';
        example = {
          profile = "custom";
          sensitivity = 1.2;
          move_up = [
            "W"
            "UP"
          ];
          map = "M";
        };
      };
      merged = {
        settings = {
          file = "settings.ini";
          format = flatFormat "on" "off";
          example = {
            resolution = "2560x1440";
            frame_generation = "2x";
            hdr = true;
          };
          description =
            version:
            settingsDescription "larp" ''
              The keys and their values are in the
              [settings table](${source}/v${version}/crates/larp-game/src/settings.rs)
              and, for a file the game wrote itself, in its comments. See
              also the [recommended settings](${source}/v${version}/docs/recommended-settings.md).
            '';
        };
        menu = {
          file = "menu_style.ini";
          format = flatFormat "1" "0";
          example = {
            console = "series-s";
            style = "new";
            recommend_prompt = "never";
          };
          description = version: ''
            Start options of the F10 menu, written at each launch into
            `menu_style.ini` beside `settings.ini` in the same way as
            {option}`programs.larp.settings`: the console model (`console`),
            the menu's look (`style`), the memory budgets (`stream_budget`,
            `card_budget`) and the input choices listed in `menu_choices` of
            the [launcher source](${source}/v${version}/apps/larp/src/run.rs).
            `recommend_prompt = "never"` turns off the panel of
            [recommended settings](${source}/v${version}/docs/recommended-settings.md)
            a new install opens with.
          '';
        };
      };
      packageFiles = { };
    };

    vodka = rec {
      title = "VODKA";
      summary = "the performance-focused fork of LarpCity, which runs the Xbox Series release of Grand Theft Auto VI (GTA 6) through Proton";
      source = "https://github.com/skuza-oss/vodka/blob";
      environmentDocs = version: ''
        See the [README](${source}/v${version}/README.md) for the runtime
        variables and the [Linux guide](${source}/v${version}/linux/README.md)
        for those of the launch scripts.
      '';
      argsDocs = version: "[command line section](${source}/v${version}/README.md#command-line)";
      argsVariable = "GTAVI_VODKA_ARGS";
      # As linux/common.sh resolves it.
      dataDir = "\${LARP_LINUX_DATA:-\${LARP_DATA_DIR:-\${XDG_DATA_HOME:-$HOME/.local/share}/vodka/data}}/${titleFolder}";
      bindings = {
        option = "bindings";
        file = "bindings.ini";
        variable = "LARP_MNK_BINDINGS";
        toValue = toString;
        format = flatFormat "1" "0";
        docs = version: ''
          See the [keyboard and mouse section](${source}/v${version}/README.md#native-pc-keyboard--mouse-controls)
          and the default file in the
          [source](${source}/v${version}/crates/larp-hle/src/modules/gameinput/mnk.rs)
          for the keys.
        '';
        example = {
          Sensitivity = 0.15;
          InvertY = false;
          MoveUp = [
            "W"
            "Up"
          ];
          Horn = "N";
        };
      };
      merged = {
        settings = {
          file = "settings.ini";
          format = flatFormat "on" "off";
          example = {
            first_person_fov = 90;
            ray_reconstruction = false;
            vignette = false;
          };
          description =
            version:
            settingsDescription "vodka" ''
              The keys and their values are in the
              [settings table](${source}/v${version}/crates/larp-game/src/settings.rs)
              and, for a file the game wrote itself, in its comments. See
              also the [screen effects](${source}/v${version}/README.md#post-processing--screen-effects)
              of the README.
            '';
        };
      };
      packageFiles = {
        ultrawide = {
          argument = "ultrawideOptions";
          file = "uw-options.ini";
          format = flatFormat "true" "false";
          example = {
            auto_res = true;
            fov_scale = 1.1;
            hud_scale = 0.9;
            loading_art = "fill";
          };
          description = version: ''
            Options of the built-in ultrawide patches, which
            `LARP_ULTRAWIDE` turns on. Booleans become `true` and `false`.
            They are installed as `ultrawide/uw-options.ini` beside
            `vodka.exe`, the only place VODKA reads them from: left empty,
            the patches run on their defaults, since the store keeps VODKA
            from writing that file itself.

            See the [ultrawide section](${source}/v${version}/README.md#ultrawide-built-in-vi-ultrawide)
            and the commented template in the
            [source](${source}/v${version}/crates/larp-ultrawide/src/options.rs)
            for the keys.
          '';
        };
      };
    };
  };

  titleOptions =
    name: spec:
    let
      cfg = config.programs.${name};
      inherit (cfg.package) version;
    in
    {
      enable = mkEnableOption "${spec.title}, ${spec.summary}, with its menu entry";

      package = mkOption {
        type = types.package;
        default = pkgs.callPackage ../pkgs/${name}/package.nix { };
        defaultText = literalExpression "pkgs.callPackage ./pkgs/${name}/package.nix { }";
        description = "The ${name} package the options below are applied to.";
      };

      gameDir = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "/mnt/games/title";
        description = ''
          Folder holding `game_scarlett_master.exe`, directly or in a `game`
          subfolder. Left unset, the menu entry asks for it on the first
          launch and saves it in `~/.config/${name}/linux.env`.
        '';
      };

      protonPath = mkOption {
        type = types.nullOr (types.either types.path types.str);
        default = null;
        example = "/home/alice/.local/share/Steam/compatibilitytools.d/GE-Proton11-17";
        description = ''
          Proton install to run with. Left unset, the launch scripts pick the
          newest GE-Proton they find in Steam's folders.
        '';
      };

      args = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [
          "--console"
          "series-s"
        ];
        description = ''
          Arguments for `${name}.exe run`, as in the ${spec.argsDocs version}.
          A command line that carries its own arguments after `--` replaces
          them.
        '';
      };

      environment = mkOption {
        type = types.attrsOf (
          types.nullOr (
            types.oneOf [
              types.bool
              types.int
              types.float
              types.str
              types.path
            ]
          )
        );
        default = { };
        example = {
          LARP_FRAME_RATE = 60;
          LARP_DISPLAY_MODE = "borderless";
          LARP_MOUSE_INVERT_Y = true;
        };
        description = ''
          Environment variables for the launch scripts and the runtime, under
          their upstream names. Booleans become `1` and `0`, and `null` leaves
          a variable out. A variable set in the calling shell wins over this
          option, which wins over `~/.config/${name}/linux.env` and over
          {option}`programs.${name}.settings`.

          ${spec.environmentDocs version}
        '';
      };

      ${spec.bindings.option} = mkOption {
        inherit (spec.bindings.format) type;
        default = { };
        inherit (spec.bindings) example;
        description = ''
          Keyboard and mouse settings, written to a `${spec.bindings.file}`
          in the store that `${spec.bindings.variable}` points to. A list
          binds several inputs to one action. Left empty, ${spec.title} keeps
          its own file, which its in-game menu can edit. Once set here the
          file is read-only, so changes made in that menu are not saved.

          ${spec.bindings.docs version}
        '';
      };

      finalPackage = mkOption {
        type = types.package;
        readOnly = true;
        description = "The package with the options of this module applied.";
      };
    }
    // lib.mapAttrs (
      _: file:
      mkOption {
        inherit (file.format) type;
        default = { };
        inherit (file) example;
        description = file.description version;
      }
    ) (spec.merged // spec.packageFiles);

  titleConfig =
    name: spec:
    let
      cfg = config.programs.${name};
      bindings = cfg.${spec.bindings.option};
      declared = lib.filterAttrs (option: _: cfg.${option} != { });
      generate = option: file: file.format.generate file.file cfg.${option};

      packageArguments = lib.mapAttrs' (
        option: file: lib.nameValuePair file.argument (generate option file)
      ) (declared spec.packageFiles);
    in
    mkMerge [
      {
        programs.${name} = {
          environment = mkMerge [
            (mkIf (cfg.gameDir != null) { LARP_GAME_EXE = cfg.gameDir; })
            (mkIf (cfg.protonPath != null) { PROTONPATH = toString cfg.protonPath; })
            (mkIf (cfg.args != [ ]) { ${spec.argsVariable} = lib.escapeShellArgs cfg.args; })
            (mkIf (bindings != { }) {
              ${spec.bindings.variable} = spec.bindings.toValue (
                spec.bindings.format.generate spec.bindings.file bindings
              );
            })
          ];

          finalPackage = configure {
            package = if packageArguments == { } then cfg.package else cfg.package.override packageArguments;
            environment = lib.mapAttrs (_: toValueString "1" "0") (
              lib.filterAttrs (_: value: value != null) cfg.environment
            );
            merged = lib.mapAttrsToList (option: file: {
              target = "${spec.dataDir}/${file.file}";
              source = generate option file;
            }) (declared spec.merged);
          };
        };
      }
      (mkIf cfg.enable (install [ cfg.finalPackage ]))
    ];
in
{
  options.programs = lib.mapAttrs titleOptions titles;

  config = mkMerge (lib.mapAttrsToList titleConfig titles);
}
