#!/usr/bin/env bash
# Run: bash tests/bootstrap.test.sh
#
# bootstrap.sh against a throwaway HOME, with `brew` stubbed so nothing installs.
#   - main: only the 00-base Brewfile runs when the others are declined
#   - the chosen prompt is linked, and recorded outside the repo
#   - a real config it replaces is moved into ~/.dotfiles-backup/<date>/
#   - git name/email land in the global config, never in the repo
#   - get_repo clones (from this repo's path, so no network)
#   - git identity follows git's own --global file choice, and refuses the repo
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $(uname -s) != Darwin ]]; then echo "SKIP bootstrap: main runs the Linux installer off macOS"; exit 0; fi
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail=0
bad() { echo "FAIL $1"; fail=1; }

export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" GIT_CONFIG_NOSYSTEM=1
unset GIT_CONFIG_GLOBAL DOTFILES BACKUP_DIR
mkdir -p "$HOME" "$tmp/bin"
# brew logs its arguments; starship only has to exist for link-dotfiles' guard
printf '#!/bin/sh\necho "$*" >>"%s"\n' "$tmp/brew.log" >"$tmp/bin/brew"
printf '#!/bin/sh\n' >"$tmp/bin/starship"
chmod +x "$tmp/bin/brew" "$tmp/bin/starship"
export PATH="$tmp/bin:$PATH"

echo old-vimrc >"$HOME/.vimrc"
status_before="$(git -C "$ROOT" status --porcelain)"
second="$(cd "$ROOT" && ls starship-config/*.toml | head -1)"

# --- main: decline 3 optional Brewfiles, prompt #2, name, email
printf 'n\nn\nn\n2\nTest User\nt@t\n' >"$tmp/answers"
BOOTSTRAP_TTY="$tmp/answers" BACKUP_DIR="$HOME/.dotfiles-backup/run1" \
  "$BASH" "$ROOT/bin/bootstrap.sh" >"$tmp/out" 2>&1 || { bad "bootstrap.sh exited non-zero"; cat "$tmp/out"; }

[[ "$(grep '^bundle' "$tmp/brew.log" 2>/dev/null)" == "bundle --file=$ROOT/brew/00-base/Brewfile" ]] \
  || bad "brew bundle calls were '$(grep '^bundle' "$tmp/brew.log" 2>/dev/null)', expected only 00-base"
[[ "$(cat "$HOME/.config/dotfiles/prompt" 2>/dev/null)" == "$second" ]] \
  || bad "prompt file is '$(cat "$HOME/.config/dotfiles/prompt" 2>/dev/null)', expected '$second'"
[[ "$(readlink "$HOME/.config/starship.toml")" == "$ROOT/$second" ]] \
  || bad "starship.toml links to '$(readlink "$HOME/.config/starship.toml")', expected '$ROOT/$second'"
[[ "$(cat "$HOME/.dotfiles-backup/run1/.vimrc" 2>/dev/null)" == old-vimrc ]] \
  || bad "old .vimrc not in .dotfiles-backup/run1/"
[[ -L "$HOME/.vimrc" ]] || bad "\$HOME/.vimrc is not a link after bootstrap"
[[ "$(git config --file "$HOME/.gitconfig" user.email)" == t@t ]] \
  || bad "user.email not written to \$HOME/.gitconfig"
[[ "$(git -C "$ROOT" status --porcelain)" == "$status_before" ]] || bad "bootstrap changed files in the repo"
[[ "$(git -C "$ROOT" config --local --get user.name)" == "Test User" ]] && bad "git name written into the repo's local config"

# --- the steps below run one at a time from the sourced script
run() { ( BOOTSTRAP_LIB=1; source "$ROOT/bin/bootstrap.sh"; exec 3<"$tmp/answers2"; "$@" ) >/dev/null 2>&1; }
: >"$tmp/answers2"

# get_repo clones when the checkout is missing
run eval 'DOTFILES="$tmp/clone" REPO_URL="$ROOT" FROM_CHECKOUT=false; get_repo'
[[ -f "$tmp/clone/bin/link-dotfiles.sh" ]] || bad "get_repo did not clone into \$DOTFILES"

# no ~/.gitconfig but an XDG one: write the XDG one, as `git config --global` would
rm -f "$HOME/.gitconfig"; mkdir -p "$XDG_CONFIG_HOME/git"; : >"$XDG_CONFIG_HOME/git/config"
printf 'X User\nx@x\n' >"$tmp/answers2"; run set_git_identity
[[ "$(git config --file "$XDG_CONFIG_HOME/git/config" user.email)" == x@x && ! -e "$HOME/.gitconfig" ]] \
  || bad "identity did not go to the XDG git config"

# a global config that resolves into the repo is refused
mkdir -p "$tmp/fakerepo"; : >"$tmp/fakerepo/gitconfig"; ln -s "$tmp/fakerepo/gitconfig" "$HOME/.gitconfig"
printf 'Other\no@o\n' >"$tmp/answers2"; run eval 'DOTFILES="$tmp/fakerepo"; set_git_identity'
grep -q 'o@o' "$tmp/fakerepo/gitconfig" && bad "wrote a git identity into the repo through a symlink"

[[ $fail -eq 0 ]] && echo "PASS bootstrap: base Brewfile only, prompt linked, backup in .dotfiles-backup, git identity outside the repo (bash $BASH_VERSION)"
exit $fail
