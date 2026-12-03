#!/usr/bin/env bash
# Run: bash tests/show-maps.test.sh
#
# show-maps.sh must print each map line in kitty.conf with the comment lines directly above it,
# and nothing else: no settings, no comments that belong to other lines, no divider lines.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/kitty.conf" <<'CONF'
# Fonts
font_size 14

# ═══════════════
# Layouts
map ctrl+u goto_layout tall
map ctrl+i goto_layout fat

# Open config in nvim
editor nvim
# ===================================
# Sessions.
# Second line of the sessions comment.
# ===================================
map kitty_mod+s goto_session ~/sessions
  map ctrl+x close_window
CONF

out="$(bash "$ROOT/kitty/scripts/show-maps.sh" "$tmp/kitty.conf")"
want="# Layouts
map ctrl+u goto_layout tall
map ctrl+i goto_layout fat

# Sessions.
# Second line of the sessions comment.
map kitty_mod+s goto_session ~/sessions
  map ctrl+x close_window"

if [[ $out == "$want" ]]; then
  echo "PASS show-maps prints only map lines and their comments"
else
  echo "FAIL show-maps output differs"
  diff <(printf '%s\n' "$want") <(printf '%s\n' "$out")
  exit 1
fi
