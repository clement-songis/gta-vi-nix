{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  bash,
  coreutils,
  gnused,
  gnugrep,
  gawk,
  curl,
  cabextract,
  winetricks,
  umu-launcher,
  wineWow64Packages,
  kdePackages,
}:

# LarpCity's prebuilt Linux/Proton release, run from the store: the release's
# own linux/run.sh and linux/setup.sh keep saves, settings, caches and the
# Proton prefix under ~/.local/share/larp and ~/.cache/larp.
let
  runtimePath = lib.makeBinPath [
    umu-launcher
    winetricks
    # winetricks drives the prefix through a host wine and wineserver.
    wineWow64Packages.stable
    cabextract
    curl
    coreutils
    gnused
    gnugrep
    gawk
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "larp";
  version = "1.3.1";

  src = fetchurl {
    url = "https://github.com/larpcity/larp/releases/download/v${finalAttrs.version}/larp-v${finalAttrs.version}-linux-linux-FULL.zip";
    hash = "sha256-8pDLhB6pKHOD47pVl5X/PURHeuJ/DKmdZPfJ5zi+mZ4=";
  };

  sourceRoot = "Larp";

  nativeBuildInputs = [
    unzip
    makeWrapper
    copyDesktopItems
  ];

  buildInputs = [ bash ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/larp
    cp -r . $out/share/larp/
    # The zip stores the scripts without their executable bit.
    chmod +x $out/share/larp/linux/*.sh

    # makeWrapper, not wrapProgram: the scripts locate the package from their own path.
    makeWrapper $out/share/larp/linux/run.sh $out/bin/larp-run \
      --prefix PATH : ${runtimePath} \
      --run ${lib.escapeShellArg (import ../../lib/declared-args.nix "GTAVI_LARP_ARGS")}
    makeWrapper $out/share/larp/linux/setup.sh $out/bin/larp-setup --prefix PATH : ${runtimePath}

    install -Dm755 ${../../lib/title-launcher.sh} $out/bin/larp
    wrapProgram $out/bin/larp \
      --set LAUNCHER_TITLE LarpCity \
      --set LAUNCHER_NAME larp \
      --set LAUNCHER_PREFIX larp/pfx \
      --set LAUNCHER_RUN "larp-run --setup --no-tail" \
      --set LAUNCHER_LOG_HINT "Sortie du jeu : play.log, dans ~/.local/share/larp" \
      --prefix PATH : $out/bin:${
        lib.makeBinPath [
          kdePackages.kdialog
          coreutils
        ]
      }

    install -Dm644 ${./larp.svg} $out/share/icons/hicolor/scalable/apps/larp.svg

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "larp";
      desktopName = "LarpCity";
      genericName = "GTA VI compatibility layer";
      comment = "Play the Xbox Series release of Grand Theft Auto VI (GTA 6) on Linux through Proton, from your own copy of the game";
      exec = "larp";
      icon = "larp";
      categories = [ "Game" ];
      keywords = [
        "GTA"
        "GTA 6"
        "GTA6"
        "GTA VI"
        "Grand Theft Auto"
        "Xbox"
        "Proton"
      ];
      extraConfig = {
        "GenericName[fr]" = "Couche de compatibilité pour GTA VI";
        "Comment[fr]" =
          "Jouer à la version Xbox Series de Grand Theft Auto VI (GTA 6) sous Linux via Proton, à partir de votre propre copie du jeu";
      };
    })
  ];

  meta = {
    description = "Compatibility layer that runs the Xbox Series release of Grand Theft Auto VI (GTA 6) through Proton (prebuilt release)";
    homepage = "https://github.com/larpcity/larp";
    # larp.exe is GPL; the zip also ships DLSS, FidelityFX, Agility SDK and MSVC runtime DLLs.
    license = with lib.licenses; [
      gpl3Plus
      unfreeRedistributable
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "larp";
  };
})
