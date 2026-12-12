#!/bin/bash
# Installs a pre-push hook that runs the card gate on what is about to be pushed (against origin/main).
# usage: tools/install_git_hooks.sh cn|en
set -euo pipefail
SITE=${1:?cn|en}
REPO=$(cd "$(dirname "$0")/.." && pwd)
HOOK=$(git -C "$REPO" rev-parse --git-path hooks)/pre-push
mkdir -p "$(dirname "$HOOK")"
cat > "$HOOK" <<EOF
#!/bin/bash
# InLight card gate (installed by tools/install_git_hooks.sh)
REPO="$REPO"
OUT=\${GATE_OUT:-/tmp/inlight_gate_$SITE}
mkdir -p "\$OUT"
git -C "\$REPO" fetch -q origin main 2>/dev/null || true
python3 "\$REPO/tools/inlight_card_gate.py" --site $SITE --repo "\$REPO" --new-since origin/main --out "\$OUT" || { echo "pre-push: card gate FAILED (see \$OUT). Push blocked." >&2; exit 1; }
EOF
chmod +x "$HOOK"
echo "installed $HOOK"
