# Shell snippet for a makeWrapper --run in front of an upstream run.sh: appends
# the arguments held in `variable`, unless the caller passes its own after --
# or asks for a mode that takes none.
variable: ''
  if [ -n "''${${variable}:-}" ]; then
    case " $* " in
      *" -- "* | *" --config "* | *" --help "* | *" -h "*) ;;
      *) eval "set -- \"\$@\" -- ''$${variable}" ;;
    esac
  fi
''
