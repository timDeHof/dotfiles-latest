#!/usr/bin/env bash
#
# bootstrap.sh — set up a machine from this repo. Safe to re-run.
#
#   1. install Homebrew (macOS) or the dnf/apt packages (Fedora/Ubuntu),
#      plus JetBrainsMono Nerd Font (the glyphs below need it)
#   2. clone the repo to ~/github/dotfiles-latest, or pull it if it is there
#   3. install the Brewfiles (macOS)
#   4. choose a starship prompt
#   5. back up the configs it replaces to ~/.dotfiles-backup/<date>/, then link
#   6. ask for git user.name and user.email, written to the global git config only
#
# New machine:
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/timDeHof/dotfiles-latest/main/bin/bootstrap.sh)"
# From a checkout (uses that checkout, skips the clone):
#   ./bin/bootstrap.sh
#
# Must run on macOS's stock bash 3.2: no mapfile, no associative arrays, and no
# $'\u…' escapes, so the Nerd Font glyphs are literal characters in this file.
# Set NO_COLOR=1 for plain output.
set -euo pipefail

REPO_URL="${DOTFILES_REPO_URL:-https://github.com/timDeHof/dotfiles-latest.git}"
DOTFILES="${DOTFILES:-$HOME/github/dotfiles-latest}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.dotfiles-backup/$(date +%Y-%m-%d_%H%M%S)}"
TTY="${BOOTSTRAP_TTY:-/dev/tty}"  # answers come from here, so `curl | bash` works too

FROM_CHECKOUT=false
if [[ -f "$(dirname "${BASH_SOURCE[0]:-/nonexistent/x}")/link-dotfiles.sh" ]]; then
  DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  FROM_CHECKOUT=true
fi

# ── output ──────────────────────────────────────────────────────────────────
if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
  B=$'\033[1m' D=$'\033[2m' R=$'\033[31m' G=$'\033[32m' Y=$'\033[33m'
  M=$'\033[35m' C=$'\033[36m' PILL=$'\033[30;45m' PILL_OK=$'\033[30;42m' X=$'\033[0m'
else
  B="" D="" R="" G="" Y="" M="" C="" PILL="" PILL_OK="" X=""
fi
# Nerd Font glyphs (Font Awesome, Powerline and Codicons ranges)
I_OK="" I_ERR="" I_WARN="" I_ASK="" I_DOT=""
I_CAP_L="" I_CAP_R="" I_ROCKET="" I_DIR="" I_CLOCK=""
I_PKG="" I_GITHUB="" I_BREW="" I_TERM="" I_LINK=""
I_GIT="" I_USER="" I_BOX="" I_APPLE="" I_LINUX=""

STEP=0 STEPS=6 STEP_NAME="" PROMPT_CHOICE="unchanged" GIT_IDENT="unchanged"
TILDE="~"

tilde() { printf '%s' "${1/#$HOME/$TILDE}"; }
banner() {
  local os_icon="$I_LINUX" os="Linux"
  if [[ $(uname -s) == Darwin ]]; then os_icon="$I_APPLE" os="macOS"; fi
  printf '\n  %s╭─%s %s%s  dotfiles bootstrap%s\n' "$M" "$X" "$B" "$I_ROCKET" "$X"
  printf '  %s╰─%s %s%s  %s   %s  %s%s\n' "$M" "$X" "$D" "$os_icon" "$os" "$I_DIR" "$(tilde "$DOTFILES")" "$X"
}
# pill COLOR TEXT: text on a colored background between rounded powerline caps
pill() {
  local fg="${M}" bg="$PILL"
  [[ $1 == ok ]] && fg="$G" bg="$PILL_OK"
  printf '%s%s%s%s %s %s%s%s%s' "$fg" "$I_CAP_L" "$X" "$bg" "$2" "$X" "$fg" "$I_CAP_R" "$X"
}
# step ICON "Title": a pill with the step count, then a dim rule
step() {
  STEP=$((STEP + 1)) STEP_NAME="$2"
  if [[ -z $X ]]; then printf '\n[%d/%d] %s\n' "$STEP" "$STEPS" "$2"; return 0; fi
  local rule; rule="$(printf '─%.0s' $(seq 1 $((40 - ${#2}))))"
  printf '\n %s %s%s%s %s%s%s\n' "$(pill step "$1  $STEP/$STEPS")" "$B" "$2" "$X" "$D" "$rule" "$X"
}
ok()   { printf '   %s%s%s  %s\n' "$G" "$I_OK" "$X" "$*"; }
info() { printf '   %s%s%s  %s\n' "$C" "$I_DOT" "$X" "$*"; }
warn() { printf '   %s%s  %s%s\n' "$Y" "$I_WARN" "$*" "$X" >&2; }
die()  { printf '   %s%s  %s%s\n' "$R" "$I_ERR" "$*" "$X" >&2; exit 1; }
# ask "question" "default" ["hint"]: prints the answer, or the default on an empty reply
ask() {
  local r="" hint="${3:-${2:-}}"
  printf '   %s%s%s  %s%s%s %s%s%s %s%s%s ' \
    "$C" "$I_ASK" "$X" "$B" "$1" "$X" "$D" "${hint:+($hint)}" "$X" "$C" "$I_DOT" "$X" >&2
  read -r r <&3 || true
  [[ -t 3 ]] || printf '%s\n' "$r" >&2  # answers from a file: show them, as typing would
  printf '%s' "${r:-${2:-}}"
}

# ── steps ───────────────────────────────────────────────────────────────────
install_base() {
  case "$(uname -s)" in
    Darwin)
      if command -v brew >/dev/null 2>&1; then
        ok "Homebrew $(brew --version 2>/dev/null | head -1 | cut -d' ' -f2) already installed"
        return 0
      fi
      info "Installing Homebrew (it also installs git via the Command Line Tools)"
      # <&3: the installer runs non-interactive (and cannot sudo) when stdin is a pipe
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" <&3
      for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [[ -x $b ]]; then eval "$("$b" shellenv)"; break; fi
      done
      ok "Homebrew installed"
      ;;
    Linux)
      # shortcut: a fixed list, since the repo has no Linux package file. Add one if this grows.
      local pkgs="git curl zsh tmux fzf ripgrep fd-find bat zoxide neovim fontconfig"
      info "Installing ${B}$pkgs${X}"
      if command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y $pkgs
      elif command -v apt-get >/dev/null 2>&1; then
        sudo apt-get update && sudo apt-get install -y $pkgs
      else
        die "no dnf or apt-get found; install these yourself: $pkgs"
      fi
      # zsh/prompt.zsh needs starship, and apt does not carry it everywhere
      command -v starship >/dev/null 2>&1 || curl -sS https://starship.rs/install.sh | sh -s -- -y
      ok "Packages installed"
      ;;
    *) die "unsupported OS: $(uname -s)" ;;
  esac
}

install_font() {
  local dir="$HOME/.local/share/fonts/JetBrainsMono"
  case "$(uname -s)" in
    Darwin)
      if ls "$HOME"/Library/Fonts/JetBrainsMono*NerdFont* /Library/Fonts/JetBrainsMono*NerdFont* >/dev/null 2>&1; then
        ok "JetBrainsMono Nerd Font already installed"
        return 0
      fi
      info "Installing JetBrainsMono Nerd Font"
      if ! brew install --cask font-jetbrains-mono-nerd-font; then
        warn "font install failed; icons may show as boxes"
        return 0
      fi
      ;;
    Linux)
      if fc-list 2>/dev/null | grep -qi 'JetBrainsMono.*Nerd'; then
        ok "JetBrainsMono Nerd Font already installed"
        return 0
      fi
      info "Installing JetBrainsMono Nerd Font to $(tilde "$dir")"
      mkdir -p "$dir"
      if ! curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C "$dir"; then
        warn "font download failed; icons may show as boxes"
        return 0
      fi
      fc-cache -f "$dir" >/dev/null
      ;;
  esac
  ok "JetBrainsMono Nerd Font installed ${D}(set it as your terminal font)${X}"
}

get_repo() {
  if $FROM_CHECKOUT; then
    ok "Using this checkout at $(tilde "$DOTFILES")"
  elif [[ -e $DOTFILES/.git ]]; then
    info "Updating $(tilde "$DOTFILES")"
    if git -C "$DOTFILES" pull --ff-only; then ok "Up to date"
    else warn "pull failed; continuing with the current checkout"; fi
  else
    info "Cloning ${D}$REPO_URL${X}"
    mkdir -p "$(dirname "$DOTFILES")"
    git clone "$REPO_URL" "$DOTFILES"
    ok "Cloned to $(tilde "$DOTFILES")"
  fi
}

install_brewfiles() {
  if [[ $(uname -s) != Darwin ]]; then ok "Skipped (not macOS)"; return 0; fi
  local f name
  for f in "$DOTFILES"/brew/*/Brewfile; do
    name="$(basename "$(dirname "$f")")"
    if [[ $name != 00-base ]]; then
      [[ $(ask "Install the $name Brewfile?" n "y/N") == [yY]* ]] || continue
    fi
    info "brew bundle ${B}$name${X}"
    if brew bundle --file="$f"; then ok "$name done"
    else warn "some packages in $name did not install"; fi
  done
}

choose_prompt() {
  local opts=(starship/starship.toml) f n i=1 label
  for f in "$DOTFILES"/starship-config/*.toml; do opts+=("${f#"$DOTFILES"/}"); done
  for f in "${opts[@]}"; do
    label="$(basename "$f" .toml)"
    if [[ $i -eq 1 ]]; then label="$label ${D}(default)${X}"; fi
    printf '     %s%2d%s  %s\n' "$C" "$i" "$X" "$label" >&2
    i=$((i + 1))
  done
  n="$(ask "Prompt number" 1)"
  if [[ ! $n =~ ^[0-9]+$ ]] || (( n < 1 || n > ${#opts[@]} )); then
    warn "no prompt '$n'; using 1"
    n=1
  fi
  PROMPT_CHOICE="${opts[$((n - 1))]}"
  mkdir -p "$HOME/.config/dotfiles"
  printf '%s\n' "$PROMPT_CHOICE" >"$HOME/.config/dotfiles/prompt"
  ok "Prompt set to ${B}$(basename "$PROMPT_CHOICE" .toml)${X}"
}

link_configs() {
  info "Replaced files go to $(tilde "$BACKUP_DIR")"
  echo
  DOTFILES_BACKUP_DIR="$BACKUP_DIR" "$DOTFILES/bin/link-dotfiles.sh"
}

# real_path FILE: physical path, following one symlink (stock macOS has no realpath -m)
real_path() {
  local p="$1" t
  if [[ -L $p ]]; then
    t="$(readlink "$p")"
    [[ $t == /* ]] || t="$(dirname "$p")/$t"
    p="$t"
  fi
  printf '%s/%s' "$(cd "$(dirname "$p")" 2>/dev/null && pwd -P)" "$(basename "$p")"
}

set_git_identity() {
  # the same file `git config --global` writes: ~/.gitconfig, unless only the XDG one exists
  local cfg="${GIT_CONFIG_GLOBAL:-$HOME/.gitconfig}" xdg="${XDG_CONFIG_HOME:-$HOME/.config}/git/config" name email
  if [[ -z ${GIT_CONFIG_GLOBAL:-} && ! -e $cfg && -e $xdg ]]; then cfg="$xdg"; fi
  info "Stored in $(tilde "$cfg"), never in the repo"
  # the repo is public: refuse a config that resolves into it
  if [[ $(real_path "$cfg") == "$(cd "$DOTFILES" && pwd -P)"/* ]]; then
    warn "$(tilde "$cfg") resolves into the repo; not writing name or email to it"
    return 0
  fi
  name="$(ask "user.name" "$(git config --file "$cfg" user.name || true)")"
  email="$(ask "user.email" "$(git config --file "$cfg" user.email || true)")"
  if [[ -z $name || $email != *@* ]]; then
    warn "name is empty or email has no @; git identity not set"
    return 0
  fi
  if [[ -f $cfg ]]; then
    mkdir -p "$BACKUP_DIR"
    cp "$cfg" "$BACKUP_DIR/"
  fi
  git config --file "$cfg" user.name "$name"
  git config --file "$cfg" user.email "$email"
  GIT_IDENT="$name <$email>"
  ok "Git identity set"
}

summary() {
  local took; took="$(printf '%dm%02ds' $((SECONDS / 60)) $((SECONDS % 60)))"
  if [[ -n $X ]]; then
    printf '\n %s  %s%s  %s%s\n\n' "$(pill ok "$I_OK  All set")" "$D" "$I_CLOCK" "$took" "$X"
  else
    printf '\nAll set in %s\n\n' "$took"
  fi
  printf '   %s%s  %-8s%s %s\n' "$C" "$I_TERM" prompt "$X" "$PROMPT_CHOICE"
  printf '   %s%s  %-8s%s %s\n' "$C" "$I_USER" git "$X" "$GIT_IDENT"
  printf '   %s%s  %-8s%s %s\n' "$C" "$I_BOX" backups "$X" "$(tilde "$BACKUP_DIR")"
  printf '   %s%s  %-8s%s %s\n\n' "$C" "$I_ROCKET" next "$X" "open a new terminal to load the config"
}

main() {
  exec 3<"$TTY" || die "cannot read answers from $TTY"
  trap 'rc=$?; if (( rc )); then printf "\n   %s%s  stopped at step %d/%d: %s%s\n\n" "$R$B" "$I_ERR" "$STEP" "$STEPS" "$STEP_NAME" "$X" >&2; fi' EXIT
  banner
  step "$I_PKG"    "Packages";       install_base; install_font
  step "$I_GITHUB" "Dotfiles";       get_repo
  step "$I_BREW"   "Brewfiles";      install_brewfiles
  step "$I_TERM"   "Prompt";         choose_prompt
  step "$I_LINK"   "Backup & link";  link_configs
  step "$I_GIT"    "Git identity";   set_git_identity
  summary
}

# tests source this file with BOOTSTRAP_LIB=1 to call the steps one at a time
[[ -n "${BOOTSTRAP_LIB:-}" ]] || main "$@"
