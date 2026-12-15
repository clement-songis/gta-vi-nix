# shellcheck shell=bash
# Sets the keys of a declared `key = value` file in a settings file the game
# owns, the way the game's own menu saves one: in place of the key's last
# line, whatever its section, or at the end of the file.
target=$1
declared=$2

mkdir -p "$(dirname "$target")"
[[ -e $target ]] || : > "$target"

# Both layers also read UTF-16, which awk would mangle.
case "$(head -c 2 "$target" | od -An -tx1 | tr -d ' ')" in
  fffe | feff)
    echo "$target is UTF-16: declared settings not applied" >&2
    exit 0
    ;;
esac

merged=$(mktemp)
trap 'rm -f "$merged"' EXIT

LC_ALL=C awk '
  function trimmed(text) {
    gsub(/^[ \t]+|[ \t\r]+$/, "", text)
    return text
  }

  function key_of(line,    separator) {
    sub(/^\357\273\277/, "", line)
    line = trimmed(line)
    separator = index(line, "=")
    if (separator == 0 || line ~ /^[;#[]/) return ""
    return trimmed(substr(line, 1, separator - 1))
  }

  FILENAME == ARGV[1] {
    key = key_of($0)
    if (key == "") next
    if (!(key in wanted)) order[++count] = key
    wanted[key] = trimmed(substr($0, index($0, "=") + 1))
    next
  }

  {
    lines[++total] = $0
    key = key_of($0)
    if (key in wanted) last[key] = total
  }

  END {
    ending = lines[1] ~ /\r$/ ? "\r" : ""
    for (position = 1; position <= count; position++) {
      key = order[position]
      line = key " = " wanted[key]
      if (!(key in last)) {
        lines[++total] = line ending
        continue
      }
      old = lines[last[key]]
      value = trimmed(substr(old, index(old, "=") + 1))
      comment = value ~ /^"/ ? 0 : match(value, /[;#]/)
      if (comment) line = line " " substr(value, comment)
      if (old ~ /^\357\273\277/) line = "\357\273\277" line
      lines[last[key]] = line (old ~ /\r$/ ? "\r" : "")
    }
    for (position = 1; position <= total; position++) print lines[position]
  }
' "$declared" "$target" > "$merged"

cat "$merged" > "$target"
