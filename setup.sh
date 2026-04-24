#!/usr/bin/env bash
# Kickstarter setup — 新專案套用模板
#
# 用法：在「目標專案根目錄」執行
#   bash /path/to/kickstarter/setup.sh
#
# 動作：
#   1. 複製 CLAUDE.md / AGENTS.md / GEMINI.md 範本（已存在則跳過）
#   2. 複製 .claude/、.agents/、skills-lock.json
#   3. 建 openspec/ 目錄骨架
#   4. 啟用 user-global Caveman wenyan 預設模式（~/.config/caveman/config.json）

set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd -P)"
DST="$(pwd -P)"

if [[ "$SRC" == "$DST" ]]; then
  echo "[err] 請在目標專案目錄執行，不要在 kickstarter 本身執行" >&2
  exit 1
fi

echo "[setup] 來源：$SRC"
echo "[setup] 目標：$DST"

copy_if_absent() {
  local rel="$1"
  if [[ -e "$DST/$rel" ]]; then
    echo "[skip] $rel 已存在"
  else
    mkdir -p "$DST/$(dirname "$rel")"
    cp -r "$SRC/$rel" "$DST/$rel"
    echo "[copy] $rel"
  fi
}

copy_if_absent "CLAUDE.md"
copy_if_absent "AGENTS.md"
copy_if_absent "GEMINI.md"
copy_if_absent ".claude/skills/gemini-delegation"
copy_if_absent ".claude/skills/copilot-delegation"
copy_if_absent ".claude/settings.json"
copy_if_absent ".agents"
copy_if_absent "skills-lock.json"
copy_if_absent "openspec/changes/archive/.gitkeep"
copy_if_absent "openspec/specs/.gitkeep"

# Caveman wenyan 全局預設
CAVEMAN_CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/caveman"
CAVEMAN_CFG="$CAVEMAN_CFG_DIR/config.json"
mkdir -p "$CAVEMAN_CFG_DIR"
if [[ -f "$CAVEMAN_CFG" ]]; then
  echo "[keep] $CAVEMAN_CFG 已存在，不覆寫（請手動確認 defaultMode）"
else
  cat > "$CAVEMAN_CFG" <<'EOF'
{
  "defaultMode": "wenyan"
}
EOF
  echo "[write] $CAVEMAN_CFG (defaultMode=wenyan)"
fi

echo ""
echo "[done] 設定完成。下一步："
echo "  1. 依使用 agent 編輯 CLAUDE.md / AGENTS.md / GEMINI.md"
echo "  2. 若要啟用 OpenSpec，開始在 openspec/changes/ 建 change"
echo "  3. 若有 Caveman，確認 ~/.config/caveman/config.json 的 defaultMode"
