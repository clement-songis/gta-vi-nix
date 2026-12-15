{
  lib,
  runCommand,
  makeWrapper,
  writeShellApplication,
  coreutils,
  gawk,
}:

# A thin copy of `package` whose programs start with `environment` as default
# values: a variable the caller already set keeps its value. The programs that
# launch the game first write each `merged` source into its target, a shell
# expression for a file the game owns.
{
  package,
  environment ? { },
  merged ? [ ],
}:
let
  mergeSettings = writeShellApplication {
    name = "merge-settings";
    runtimeInputs = [
      coreutils
      gawk
    ];
    text = builtins.readFile ./merge-settings.sh;
  };

  environmentFlags = lib.concatLists (
    lib.mapAttrsToList (name: value: [
      "--set-default"
      name
      value
    ]) environment
  );

  # Modes that only report must not write, and a file that cannot be written
  # must not keep the game from starting.
  mergeBeforeLaunch = ''
    case " $* " in
      *" --print-env "* | *" --dry-run "* | *" --config "* | *" --help "* | *" -h "*) ;;
      *)
        ${lib.concatMapStringsSep "\n    " (
          file:
          ''${lib.getExe mergeSettings} "${file.target}" ${file.source} || echo "${file.target}: declared settings not applied" >&2''
        ) merged}
        ;;
    esac
  '';

  launchFlags = lib.optionals (merged != [ ]) [
    "--run"
    mergeBeforeLaunch
  ];
in
if environment == { } && merged == [ ] then
  package
else
  runCommand package.name
    {
      nativeBuildInputs = [ makeWrapper ];
      inherit (package) meta;
      passthru.unwrapped = package;
    }
    ''
      mkdir -p $out/bin
      for program in ${package}/bin/*; do
        name=''${program##*/}
        case $name in
          *-setup) makeWrapper $program $out/bin/$name ${lib.escapeShellArgs environmentFlags} ;;
          *) makeWrapper $program $out/bin/$name ${
            lib.escapeShellArgs (environmentFlags ++ launchFlags)
          } ;;
        esac
      done
      ln -s ${package}/share $out/share
    ''
