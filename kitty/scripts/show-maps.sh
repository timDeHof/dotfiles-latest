#!/usr/bin/env bash
# Prints each map line in kitty.conf with the comment lines directly above it.
# Used by the kitty_mod+/ overlay in kitty.conf, which pipes it into less.
conf="${1:-$HOME/.config/kitty/kitty.conf}"
awk '
  # divider lines such as "# =====" or "# ═════" are decoration, not help text
  /^[[:space:]]*#[[:space:]]*[=═─-]+[[:space:]]*$/ { next }
  /^[[:space:]]*#/ { c = c $0 "\n"; next }
  /^[[:space:]]*map[[:space:]]/ {
    if (c != "" && shown) print ""   # a blank line before each commented group
    printf "%s%s\n", c, $0
    c = ""; shown = 1; next
  }
  # a blank or setting line ends the comment block, so it does not attach to a later map
  { c = "" }
' "$conf"
