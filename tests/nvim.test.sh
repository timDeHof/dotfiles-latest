#!/usr/bin/env bash
# Run: bash tests/nvim.test.sh
#
# Runs the headless Neovim checks in tests/nvim/ against this repo's config (nvim/dehott-nvim),
# using the plugins and parsers already installed under ~/.local/share/nvim. Fixtures are built
# in a temp folder. Skips when Neovim or its plugins are missing, as in CI: a skip is not a pass.
# oil.lua moves one uniquely named test file into the real ~/.Trash and then removes it.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
plugins="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/pack/core/opt"
if ! command -v nvim >/dev/null || [[ ! -d $plugins/snacks.nvim ]]; then
  echo "SKIP nvim tests: Neovim or its plugins are not installed"
  exit 0
fi

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/config" "$tmp/emptydir" "$tmp/envtest" "$tmp/tstest" \
  "$tmp/oiltest/trash" "$tmp/oiltest/watch" "$tmp/oiltest/hidden" "$tmp/oiltest/tree" "$tmp/debugtest" "$tmp/neotest" "$tmp/replace" "$tmp/session"
ln -s "$ROOT/nvim/dehott-nvim" "$tmp/config/nvim"
for f in .env .env.local .env.production .env.example .env.sample notes.txt; do
  echo "FAKE_TEST_VALUE=1" > "$tmp/envtest/$f"
done
printf 'let x = 1\n' > "$tmp/tstest/t.vim"
printf -- '--- a\n+++ b\n' > "$tmp/tstest/t.diff"
printf 'local x = 1\n' > "$tmp/tstest/t.lua"
printf 'const x = 1\n' > "$tmp/tstest/t.ts"
printf '# Title\n\nText\n' > "$tmp/tstest/t.mdx"
cat > "$tmp/debugtest/app.ts" <<'EOF'
function total(items: { price: number }[]): number {
  let sum = 0;
  for (const item of items) {
    sum += item.price;
  }
  return sum;
}
console.log("total", total([{ price: 3 }, { price: 9 }]));
EOF
echo '{ "private": true, "devDependencies": { "vitest": "5.1.2" } }' > "$tmp/neotest/package.json"
cat > "$tmp/neotest/sum.test.ts" <<'EOF'
import { describe, expect, it } from "vitest";

const sum = (a: number, b: number): number => a + b;
describe("sum", () => {
  it("adds two numbers", () => {
    const got = sum(1, 2);
    expect(got).toBe(3);
  });
  it("adds wrongly", () => {
    expect(sum(1, 2)).toBe(4);
  });
});
EOF
printf 'oldName one\nkeep\n' > "$tmp/replace/[id].txt"
echo 'oldName two' > "$tmp/replace/b.txt"
echo 'oldName hidden' > "$tmp/replace/.env"
echo 'oldName ignored' > "$tmp/replace/ignored.txt"
echo 'ignored.txt' > "$tmp/replace/.ignore"
echo '{ "private": true }' > "$tmp/session/package.json"
for f in a b c; do printf 'const one = 1;\nconst two = 2;\nconst three = 3;\n' > "$tmp/session/$f.ts"; done
touch "$tmp/oiltest/watch/existing.txt" \
  "$tmp/oiltest/hidden/visible.txt" "$tmp/oiltest/hidden/.dotfile" "$tmp/oiltest/hidden/.DS_Store" \
  "$tmp/oiltest/tree/visible.txt" "$tmp/oiltest/tree/.dotfile"
# Sessions, shada and logs go to the temp folder too, not to ~/.local/state
export XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state" NVIM_TEST_DIR="$tmp"

fail=0
# run NAME DIR NVIM_ARGS...: the trailing cq exits 1 if the script errors before it quits
run() {
  local name=$1 dir=$2; shift 2
  echo "== $name"
  (cd "$dir" && nvim --headless "$@" -c cq 2>&1) || fail=1
  echo
}
T="$ROOT/tests/nvim"
run hidden "$tmp/emptydir" -c "luafile $T/hidden.lua"
run env_recent "$tmp/emptydir" -c "luafile $T/env_recent.lua"
run env_buffers "$tmp/emptydir" -c "luafile $T/env_buffers.lua"
run oil "$tmp/oiltest" -c "luafile $T/oil.lua"
run treesitter "$tmp/emptydir" -c "luafile $T/treesitter.lua"
run highlights "$tmp/emptydir" -c "luafile $T/highlights.lua"
run lsp "$tmp/emptydir" -c "luafile $T/lsp.lua"
run diagnostics "$tmp/emptydir" -c "luafile $T/diagnostics.lua"
# -V1 makes Neovim record which file set each keymap; the log keeps its messages off the output
run keymaps "$tmp/emptydir" "-V1$tmp/verbose.log" -c "luafile $T/keymaps.lua"
run debug "$tmp/debugtest" app.ts -c "luafile $T/debug.lua"
run replace "$tmp/replace" "[id].txt" -c "luafile $T/replace.lua"
run session "$tmp/session" -c "luafile $T/session.lua"
# Vitest comes from npm's cache, or the network the first time
if (cd "$tmp/neotest" && npm install --prefer-offline --no-audit --no-fund --silent); then
  run neotest "$tmp/neotest" sum.test.ts -c "luafile $T/neotest.lua"
else
  echo "== neotest"
  echo "SKIP: npm could not install vitest"
fi
run dashboard "$tmp/emptydir" -c "luafile $T/dashboard.lua"

if command -v tmux >/dev/null; then
  sock="nvim-test-$$"
  tmux -L "$sock" new-session -d -s dash -x 120 -y 40 -c "$tmp/emptydir" -e "XDG_CONFIG_HOME=$tmp/config" nvim
  for _ in $(seq 20); do
    tmux -L "$sock" capture-pane -p -t dash | grep -q "Find files" && break
    sleep 0.5
  done
  tmux -L "$sock" capture-pane -p -t dash > "$tmp/screen.txt"
  tmux -L "$sock" kill-server
  export NVIM_TEST_SCREEN="$tmp/screen.txt"
  run screen "$tmp/emptydir" --clean -c "luafile $T/screen.lua"
else
  echo "== screen"
  echo "SKIP: tmux is not installed"
fi

if [[ $fail == 0 ]]; then echo "PASS nvim tests"; else echo "FAIL nvim tests"; fi
exit $fail
