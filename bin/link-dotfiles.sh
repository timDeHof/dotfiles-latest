#!/usr/bin/env bash
#
# link-dotfiles.sh — provision the symlinks from this repo into their live
# locations. Idempotent: safe to run as often as you like.
#
# This is the symlink half of the old zshrc/zshrc-file.sh, extracted into a
# standalone script. Linking is a provisioning step, not per-shell config, so
# it does not belong in an rc file that runs on every terminal launch.
#
# Deliberately NOT carried over from zshrc-file.sh:
#   - the two LaunchAgents (autoPushGithub every 180s, tmuxKillSessions)
#   - prompt initialisation (oh-my-posh)
#   - PATH mutation
#   - the ~/.zshrc target — see the ZDOTDIR note under ENTRIES below
#
# Usage:
#   ./bin/link-dotfiles.sh --dry-run    # show what would change, touch nothing
#   ./bin/link-dotfiles.sh              # apply
#
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

DRY_RUN=false
for arg in "$@"; do
  case "$arg" in
    -n|--dry-run) DRY_RUN=true ;;
    -h|--help)    sed -n '2,22p' "${BASH_SOURCE[0]}" | sed 's/^# \?//'; exit 0 ;;
    *) echo "unknown option: $arg (try --help)" >&2; exit 2 ;;
  esac
done

if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
  BOLD=$'\033[1m'; RED=$'\033[31m'; GREEN=$'\033[32m'
  YELLOW=$'\033[33m'; BLUE=$'\033[34m'; CYAN=$'\033[36m'; DIM=$'\033[2m'; OFF=$'\033[0m'
else
  BOLD=""; RED=""; GREEN=""; YELLOW=""; BLUE=""; CYAN=""; DIM=""; OFF=""
fi
# Nerd Font glyphs, matching bin/bootstrap.sh. Literal characters: bash 3.2 has no $'\u…'.
I_OK="" I_NEW="" I_SWAP="" I_BOX="" I_SKIP=""
I_ERR="" I_WARN="" I_DOT=""

# ─────────────────────────────────────────────────────────────────────────────
# ENTRIES:  source-relative-to-repo | target | guard
#
# guard is optional and gates the entry on something actually being installed:
#   cmd:NAME    require NAME on PATH
#   path:/abs   require that path to exist
# A failed guard SKIPS the entry. It never removes an existing link.
#
# NOTE: there is intentionally no ~/.zshrc entry. ZDOTDIR points zsh at
# ~/.config/zsh, so ~/.zshrc is never sourced and linking it would be a silent
# no-op. The real zsh config is the zsh/ directory below; this repo's legacy
# zshrc/zshrc-file.sh is NOT linked anywhere and would clobber it.
# ─────────────────────────────────────────────────────────────────────────────
# bin/bootstrap.sh records the chosen prompt here. It lives outside the repo so
# the choice is never committed, and so a re-run keeps it instead of the default.
PROMPT_TOML="$(cat "$HOME/.config/dotfiles/prompt" 2>/dev/null || true)"

ENTRIES=(
  # zsh. zshenv-home MUST land at ~/.zshenv: zsh reads that from $HOME before
  # it knows about ZDOTDIR, and it is what points zsh at ~/.config/zsh.
  "zsh/zshenv-home|$HOME/.zshenv|"
  "zsh|$HOME/.config/zsh|"
  # starship.toml is referenced by zsh/prompt.zsh via $STARSHIP_CONFIG
  "${PROMPT_TOML:-starship/starship.toml}|$HOME/.config/starship.toml|cmd:starship"
  "vimrc/vimrc-file|$HOME/.vimrc|"
  "vimrc/vimrc-file|$HOME/github/obsidian_main/.obsidian.vimrc|"
  "bashrc/bashrc-file.sh|$HOME/.bashrc|"
  "tmux/tmux.conf.sh|$HOME/.tmux.conf|cmd:tmux"
  "alacritty/alacritty.toml|$HOME/.config/alacritty/alacritty.toml|cmd:alacritty"
  "kitty|$HOME/.config/kitty|cmd:kitty"
  # wezterm is intentionally unmanaged: ~/.config/wezterm/wezterm.lua is a
  # hand-tuned local config (Tokyo Night Storm / MesloLGS 19pt) and kitty is
  # the daily driver. Adding it back would clobber that with the inherited
  # 200-line upstream version.
  "ghostty|$HOME/.config/ghostty|cmd:ghostty"
  "rio|$HOME/.config/rio|cmd:rio"
  "yabai/yabairc|$HOME/.yabairc|cmd:yabai"
  "sketchybar/felixkratz-linkarzu|$HOME/.config/sketchybar|cmd:sketchybar"
  "hammerspoon|$HOME/.hammerspoon|path:/Applications/Hammerspoon.app"
  "karabiner/mxstbr|$HOME/.config/karabiner|path:/Applications/Karabiner-Elements.app"
  "ubersicht/.simplebarrc|$HOME/.simplebarrc|path:/Applications/Ubersicht.app"
  ".prettierrc.yaml|$HOME/.prettierrc.yaml|"
  "vscode/settings.json|$HOME/Library/Application Support/Code/User/settings.json|cmd:code"
  "lazygit/config.yml|$HOME/Library/Application Support/lazygit/config.yml|cmd:lazygit"
  "yazi|$HOME/.config/yazi|cmd:yazi"
  "btop|$HOME/.config/btop|cmd:btop"
  "fastfetch|$HOME/.config/fastfetch|cmd:fastfetch"
)

guard_ok() {
  local guard="$1"
  [[ -z "$guard" ]] && return 0
  case "$guard" in
    cmd:*)  command -v "${guard#cmd:}" >/dev/null 2>&1 ;;
    path:*) [[ -e "${guard#path:}" ]] ;;
    *)      echo "bad guard: $guard" >&2; return 1 ;;
  esac
}

# The repo marks files it owns with this line, so replacing one of its own
# earlier copies does not generate a pointless backup.
UNIQUE_ID="UNIQUE_ID=do_not_delete_this_line"

needs_backup() {
  local target="$1"
  if [[ -f "$target" ]] && grep -q "$UNIQUE_ID" "$target" 2>/dev/null; then
    return 1
  fi
  if [[ -d "$target" && -f "$target/UNIQUE_ID.sh" ]] \
     && grep -q "$UNIQUE_ID" "$target/UNIQUE_ID.sh" 2>/dev/null; then
    return 1
  fi
  return 0
}

TILDE="~"
tilde() { printf '%s' "${1/#$HOME/$TILDE}"; }

n_ok=0; n_create=0; n_repoint=0; n_backup=0; n_skip=0; n_err=0

# the target column fits the longest target, so no row pushes ACTION out of line
W=6
for entry in "${ENTRIES[@]}"; do
  IFS='|' read -r _ target _ <<<"$entry"
  label="$(tilde "$target")"
  if (( ${#label} > W )); then W=${#label}; fi
done

# row ICON COLOR TARGET ACTION [DETAIL]: the icon and action share COLOR, DETAIL is dim
row() {
  printf "   %s%s%s  %-${W}s  %s%s%s%s\n" "$2" "$1" "$OFF" "$3" "$2" "$4" "$OFF" "${5:+ ${DIM}$5${OFF}}"
}
# count N COLOR ICON WORD: a summary item, dimmed when N is 0
count() {
  local color="$2"
  if [[ $1 -eq 0 ]]; then color="$DIM"; fi
  printf '  %s%s %d %s%s' "$color" "$3" "$1" "$4" "$OFF"
}

if $DRY_RUN; then
  printf '   %s%s  dry run, nothing will be modified%s\n\n' "$YELLOW$BOLD" "$I_WARN" "$OFF"
fi

printf "   %s   %-${W}s  %s%s\n" "$DIM$BOLD" "TARGET" "ACTION" "$OFF"
printf '   %s%s%s\n' "$DIM" "$(printf '─%.0s' $(seq 1 $((W + 22))))" "$OFF"

for entry in "${ENTRIES[@]}"; do
  IFS='|' read -r rel target guard <<<"$entry"
  src="$DOTFILES/${rel%/}"          # strip any trailing slash so compares work
  label="$(tilde "$target")"

  if [[ ! -e "$src" && ! -L "$src" ]]; then
    row "$I_ERR" "$RED" "$label" "error" "source missing: $rel"
    ((++n_err)); continue
  fi

  if ! guard_ok "$guard"; then
    row "$I_SKIP" "$DIM" "$label" "skip" "${guard} not found"
    ((++n_skip)); continue
  fi

  if [[ -L "$target" ]]; then
    # compare with trailing slashes stripped: an older link written as
    # ".../fastfetch/" is functionally identical to ".../fastfetch"
    current="$(readlink "$target")"
    if [[ "${current%/}" == "$src" ]]; then
      row "$I_OK" "$GREEN" "$label" "ok"
      ((++n_ok)); continue
    fi
    row "$I_SWAP" "$YELLOW" "$label" "repoint" "was $(tilde "$current")"
    ((++n_repoint))
  elif [[ -e "$target" ]]; then
    if needs_backup "$target"; then
      row "$I_BOX" "$YELLOW" "$label" "backup + replace"
      ((++n_backup))
    else
      row "$I_SWAP" "$YELLOW" "$label" "replace" "repo-owned, no backup"
      ((++n_repoint))
    fi
  else
    row "$I_NEW" "$BLUE" "$label" "create"
    ((++n_create))
  fi

  $DRY_RUN && continue

  mkdir -p "$(dirname "$target")"
  if [[ -e "$target" && ! -L "$target" ]] && needs_backup "$target"; then
    if [[ -n "${DOTFILES_BACKUP_DIR:-}" ]]; then
      # set by bin/bootstrap.sh: one dated folder that mirrors the paths under $HOME
      backup="$DOTFILES_BACKUP_DIR/${target#"$HOME"/}"
      mkdir -p "$(dirname "$backup")"
    else
      backup="${target}_backup_$(date +%Y%m%d%H%M%S)"
    fi
    mv "$target" "$backup"
    printf '   %s   ╰─ backed up to %s%s\n' "$DIM" "$(tilde "$backup")" "$OFF"
  fi
  ln -snf "$src" "$target"
done

printf '   %s%s%s\n' "$DIM" "$(printf '─%.0s' $(seq 1 $((W + 22))))" "$OFF"
printf '   %ssummary:%s' "$BOLD" "$OFF"
count "$n_ok" "$GREEN" "$I_OK" ok
count "$n_create" "$BLUE" "$I_NEW" create
count "$n_repoint" "$YELLOW" "$I_SWAP" repoint
count "$n_backup" "$YELLOW" "$I_BOX" backup
count "$n_skip" "$DIM" "$I_SKIP" skip
count "$n_err" "$RED" "$I_ERR" error
echo
if $DRY_RUN; then
  printf '\n   %s%s%s  %sre-run without --dry-run to apply%s\n' "$CYAN" "$I_DOT" "$OFF" "$DIM" "$OFF"
fi
exit 0
