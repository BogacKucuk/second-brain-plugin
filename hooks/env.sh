# Ortak ayarlar. Diğer betikler bunu "." ile içeri alır.
LC_ALL=C; export LC_ALL
HOOKS_DIR="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}/hooks"
CONFIG_DIR="${SECOND_BRAIN_CONFIG_DIR:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/second-brain}"
REGISTRY="$CONFIG_DIR/workspaces.tsv"
STATE_DIR="${CLAUDE_PLUGIN_DATA:-$CONFIG_DIR/state}"
export REGISTRY STATE_DIR
