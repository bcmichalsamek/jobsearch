#!/usr/bin/env bash
# Install the job-search CLI/TUI on PATH and the OpenCode commands + skill.
#
#   ./install.sh              install (or refresh) everything
#   ./install.sh --uninstall  remove installed commands, skill and PATH links
#
# Layout:
#   CLI        -> $JOBSEARCH_BIN_DIR/jobsearch       (default ~/.local/bin)
#   TUI        -> $JOBSEARCH_BIN_DIR/jobsearch-tui
#   Commands   -> ${XDG_CONFIG_HOME:-~/.config}/opencode/commands/job/*.md
#   Skill      -> ${XDG_CONFIG_HOME:-~/.config}/opencode/skills/job-search/SKILL.md
#
# Re-run this script from the repository after pulling updates: installed
# commands and the skill are rewritten to point at this checkout.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="${JOBSEARCH_BIN_DIR:-$HOME/.local/bin}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
COMMANDS_SRC="$REPO/.opencode/commands/job"
SKILL_SRC="$REPO/.opencode/skills/job-search/SKILL.md"
COMMANDS_DST="$CONFIG_DIR/commands/job"
SKILL_DST="$CONFIG_DIR/skills/job-search/SKILL.md"

usage() {
  sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

ACTION="${1:-install}"
case "$ACTION" in
  install|--install) ACTION="install" ;;
  uninstall|--uninstall) ACTION="uninstall" ;;
  *)
    echo "Unknown argument: $ACTION" >&2
    usage >&2
    exit 2
    ;;
esac

if [[ "$ACTION" == "uninstall" ]]; then
  rm -f "$BIN_DIR/jobsearch" "$BIN_DIR/jobsearch-tui" "$SKILL_DST"
  for src in "$COMMANDS_SRC"/*.md; do
    [[ -e "$src" ]] || continue
    rm -f "$COMMANDS_DST/$(basename "$src")"
  done
  rmdir "$COMMANDS_DST" 2>/dev/null || true
  rmdir "$(dirname "$SKILL_DST")" 2>/dev/null || true
  echo "Removed installed jobsearch CLI, OpenCode commands and skill."
  exit 0
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "Warning: python3 not found — the jobsearch CLI requires Python 3." >&2
fi
command -v whiptail >/dev/null 2>&1 || \
  echo "Note: whiptail not found — the TUI needs it (e.g. apt install whiptail)." >&2
command -v node >/dev/null 2>&1 || \
  echo "Note: node not found — the optional browser fallback needs Node.js + Playwright." >&2

chmod +x "$REPO/work/search/js" "$REPO/work/search/tui"
mkdir -p "$BIN_DIR" "$COMMANDS_DST" "$(dirname "$SKILL_DST")"

ln -sfn "$REPO/work/search/js" "$BIN_DIR/jobsearch"
ln -sfn "$REPO/work/search/tui" "$BIN_DIR/jobsearch-tui"

CLI_PATH="$BIN_DIR/jobsearch"
DATA_PATH="$REPO/work/search/"
esc_cli="$(printf '%s' "$CLI_PATH" | sed 's/[&|\\]/\\&/g')"
esc_data="$(printf '%s' "$DATA_PATH" | sed 's/[&|\\]/\\&/g')"

for src in "$COMMANDS_SRC"/*.md; do
  [[ -e "$src" ]] || continue
  dst="$COMMANDS_DST/$(basename "$src")"
  sed -e "s|\./work/search/js|$esc_cli|g" -e "s|work/search/|$esc_data|g" "$src" >"$dst"
done

sed -e "s|\./work/search/js|$esc_cli|g" -e "s|work/search/|$esc_data|g" "$SKILL_SRC" >"$SKILL_DST"

echo "Installed:"
echo "  CLI        $BIN_DIR/jobsearch -> $REPO/work/search/js"
echo "  TUI        $BIN_DIR/jobsearch-tui -> $REPO/work/search/tui"
echo "  Commands   $COMMANDS_DST/ ({browse,download,mark,note,respond,search,show}.md)"
echo "  Skill      $SKILL_DST"
case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) echo "Note: $BIN_DIR is not on PATH; add it or call $BIN_DIR/jobsearch directly." ;;
esac
echo "OpenCode reloads commands and skills automatically. Try /job/search."
