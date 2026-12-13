{
  lib,
  stdenvNoCC,
  fetchurl,
  linkFarm,
  unzip,
  cabextract,
  icoutils,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  bash,
  coreutils,
  gnugrep,
  umu-launcher,
  kdePackages,
}:

# VODKA's portable Windows release, run from the store through the release's
# own linux/run.sh: saves, caches and the Proton prefix live under
# ~/.local/share/vodka and ~/.cache/vodka.
let
  # linux/setup.sh --install-compiler puts this DLL beside vodka.exe, which the
  # store forbids. URL, cabinet member and DLL hash come from that script.
  d3dcompiler = fetchurl {
    name = "d3dcompiler_47.dll";
    url = "https://download.microsoft.com/download/38ab8f6d-3676-4860-ae84-3361308b9d7f/KIT_BUNDLE_WINDOWSSDK_MEDIACREATION/Installers/61d57a7a82309cd161a854a6f4619e52.cab";
    downloadToTemp = true;
    nativeBuildInputs = [ cabextract ];
    postFetch = ''
      cabextract -q -F fil3585cb2ea5db13cc0838f8d06b5c9679 -d "$TMPDIR" "$downloadedFile"
      mv "$TMPDIR/fil3585cb2ea5db13cc0838f8d06b5c9679" "$out"
    '';
    hash = "sha256-PlbBoIZ6oEy8qUizZk/KxdUSdYZc0ESkWj/WzmNu6RQ=";
  };

  # The FSR pair scripts/get-runtimes.ps1 installs on Windows, at the revision
  # and hashes that script pins. The zip ships no upscaler runtime.
  fidelityfx =
    file: hash:
    fetchurl {
      url = "https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/raw/7539ae8b6568ad29ed78a753404351daf3b5cca7/Kits/FidelityFX/signedbin/${file}";
      inherit hash;
    };

  fsr = linkFarm "vodka-fsr" {
    "amd_fidelityfx_loader_dx12.dll" =
      fidelityfx "amd_fidelityfx_loader_dx12.dll" "sha256-4hkdPAgovkXriv/U4+wDePIpOtw0W3cqcXDtzzsCHss=";
    "amd_fidelityfx_upscaler_dx12.dll" =
      fidelityfx "amd_fidelityfx_upscaler_dx12.dll" "sha256-qtT8zMspCEplX5pPn2E70iyMA/tKD4hAFIzGVDtMys4=";
  };

  runtimePath = lib.makeBinPath [
    umu-launcher
    coreutils
    gnugrep
  ];

  # run.sh takes the game path and its settings from the environment only;
  # this file is where the desktop launcher saves the game folder.
  loadConfig = ''
    config="''${XDG_CONFIG_HOME:-$HOME/.config}/vodka/linux.env"
    if [ -f "$config" ]; then set -a; . "$config"; set +a; fi
  '';
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "vodka";
  version = "0.7.0";

  src = fetchurl {
    url = "https://github.com/skuza-oss/vodka/releases/download/v${finalAttrs.version}/vodka-win64.zip";
    hash = "sha256-WxPJprDfZXkYXg2FbAFa+sztKmXZPUgXg4uhj5iIChk=";
  };

  # The zip has no top-level folder.
  unpackPhase = ''
    runHook preUnpack
    unzip -q $src -d source
    runHook postUnpack
  '';

  sourceRoot = "source";

  nativeBuildInputs = [
    unzip
    icoutils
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

    mkdir -p $out/share/vodka
    cp -r . $out/share/vodka/
    # The zip stores the scripts without their executable bit.
    chmod +x $out/share/vodka/linux/*.sh
    install -m444 ${d3dcompiler} $out/share/vodka/d3dcompiler_47.dll

    # makeWrapper, not wrapProgram: the scripts locate the package from their own path.
    for script in run setup; do
      makeWrapper $out/share/vodka/linux/$script.sh $out/bin/vodka-$script \
        --prefix PATH : ${runtimePath} \
        --run ${lib.escapeShellArg loadConfig} \
        --set-default LARP_FSR_PATH ${fsr}
    done

    install -Dm755 ${../../lib/title-launcher.sh} $out/bin/vodka
    wrapProgram $out/bin/vodka \
      --set LAUNCHER_TITLE VODKA \
      --set LAUNCHER_NAME vodka \
      --set LAUNCHER_PREFIX vodka/proton \
      --set LAUNCHER_RUN vodka-run \
      --prefix PATH : $out/bin:${
        lib.makeBinPath [
          kdePackages.kdialog
          coreutils
        ]
      }

    # Only the Windows launcher carries the icon.
    wrestool -x --type=14 -o vodka.ico vodka-launcher.exe
    mkdir icons
    icotool -x -o icons vodka.ico
    # icotool names each image <name>_<index>_<width>x<height>x<depth>.png.
    for icon in icons/*.png; do
      size=''${icon##*_}
      size=''${size%%x*}
      install -Dm644 $icon $out/share/icons/hicolor/''${size}x$size/apps/vodka.png
    done

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "vodka";
      desktopName = "VODKA";
      comment = "Run an Xbox Series title through Proton";
      extraConfig."Comment[fr]" = "Lance un titre Xbox Series sous Proton";
      exec = "vodka";
      icon = "vodka";
      categories = [ "Game" ];
    })
  ];

  meta = {
    description = "Performance-focused fork of the larp Xbox Series compatibility layer, run through Proton (prebuilt release)";
    homepage = "https://github.com/skuza-oss/vodka";
    # vodka.exe is GPL; the package adds Microsoft's shader compiler and AMD's FSR DLLs.
    license = with lib.licenses; [
      gpl3Plus
      mit
      unfree
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "vodka";
  };
})
