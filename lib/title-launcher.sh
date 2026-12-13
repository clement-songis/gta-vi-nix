#!/usr/bin/env bash
# Desktop entry point shared by the packaged titles: asks for the game folder
# on the first launch, then hands over to the release's own launcher. Each
# package sets the LAUNCHER_* variables in its wrapper.
set -euo pipefail

title="$LAUNCHER_TITLE"
config="${XDG_CONFIG_HOME:-$HOME/.config}/$LAUNCHER_NAME/linux.env"
log="${XDG_STATE_HOME:-$HOME/.local/state}/$LAUNCHER_NAME/launcher.log"
prefix="${XDG_DATA_HOME:-$HOME/.local/share}/$LAUNCHER_PREFIX"
read -ra run_command <<< "$LAUNCHER_RUN"

fail() {
  kdialog --title "$title" --error "$1"
  exit 1
}

game_path_configured() {
  [[ -n "${LARP_GAME_EXE:-}" ]] && return 0
  [[ -f "$config" ]] || return 1
  (
    set +eu
    # shellcheck source=/dev/null
    source "$config"
    [[ -n "${LARP_GAME_EXE:-}" ]]
  )
}

if [[ $# -eq 0 ]] && ! game_path_configured; then
  game_dir="$(kdialog --title "$title : dossier du jeu" --getexistingdirectory "$HOME")" || exit 0
  if [[ ! -f "$game_dir/game_scarlett_master.exe" && ! -f "$game_dir/game/game_scarlett_master.exe" ]]; then
    fail "Ce dossier ne contient pas game_scarlett_master.exe :
$game_dir"
  fi
  mkdir -p "$(dirname "$config")"
  # linux.env is sourced by bash: %q keeps any path a plain string there.
  printf 'LARP_GAME_EXE=%q\n' "$game_dir" >> "$config"
fi

if [[ ! -d "$prefix" ]]; then
  kdialog --title "$title" --passivepopup \
    "Premier lancement : préparation du préfixe Proton, puis compilation des shaders. Comptez plusieurs minutes avant l'image." 20 &
fi

mkdir -p "$(dirname "$log")"
status=0
"${run_command[@]}" "$@" > "$log" 2>&1 || status=$?
if [[ "$status" -ne 0 ]]; then
  fail "$title s'est arrêté avec le code $status.

$(tail -n 12 "$log")

Journal du lanceur : $log${LAUNCHER_LOG_HINT:+
$LAUNCHER_LOG_HINT}"
fi
