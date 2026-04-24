# Kickstarter — Claude Code 專案通用起點

每個新專案共用的 Claude Code 規則、委派策略、OpenSpec 骨架與 Caveman Wenyan 預設模式。

## 內容

```
kickstarter/
├── CLAUDE.md                               # 通用工作規則範本（複製後補 TODO 節）
├── README.md                               # 本檔
├── setup.sh                                # 一鍵套用至新專案
├── .claude/
│   ├── settings.json                       # team-shared permission allowlist（個人 override 另存 settings.local.json）
│   └── skills/
│       ├── gemini-delegation/SKILL.md      # Gemini CLI 委派協議（含 429 fallback）
│       └── copilot-delegation/SKILL.md     # Copilot CLI 委派協議
└── openspec/
    ├── changes/archive/.gitkeep
    └── specs/.gitkeep
```

## 套用至新專案

```bash
cd /path/to/new-project
bash /mnt/d/Coding/Project/kickstarter/setup.sh
```

動作：

1. 複製 `CLAUDE.md` / `.claude/` / `openspec/` 骨架（已存在則跳過）
2. 寫 `~/.config/caveman/config.json`（`defaultMode: "wenyan"`）以啟全局 Caveman Wenyan 預設模式

## 手動套用（不跑 setup.sh）

```bash
cp /mnt/d/Coding/Project/kickstarter/CLAUDE.md ./CLAUDE.md
cp -r /mnt/d/Coding/Project/kickstarter/.claude ./
cp -r /mnt/d/Coding/Project/kickstarter/openspec ./
CAVEMAN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/caveman"
mkdir -p "$CAVEMAN_DIR"
echo '{"defaultMode": "wenyan"}' > "$CAVEMAN_DIR/config.json"
```

## 核心內容摘要

### 三層委派路由表

| 層級 | 通道 A（主） | 通道 B（fallback） | 通道 C（降級） |
|---|---|---|---|
| 大 | `gemini -m gemini-3.1-pro-preview` | `copilot --model gpt-5.4` | `gemini -m gemini-3-flash-preview` |
| 中 | `copilot --model gpt-5.4` | `gemini -m gemini-3.1-pro-preview` | `copilot --model claude-sonnet-4.6` |
| 小 | `gemini -m gemini-3-flash-preview` | `copilot --model claude-sonnet-4.6` | Claude 自為 |

Gemini Pro 易 429 → 自動切 Copilot GPT-5.4（跨家族），詳見 `gemini-delegation` skill Step 3b。

### OpenSpec 流程

```
opsx:ff → artifacts → 委派 Copilot/Gemini 實作 → opsx:verify → opsx:archive
```

### Caveman Wenyan

setup.sh 寫入 `~/.config/caveman/config.json`：

```json
{"defaultMode": "wenyan"}
```

session 啟動時 caveman plugin 讀此 config，自動進 wenyan 模式。切換：`/caveman lite|full|ultra|wenyan-lite|wenyan-ultra`。關閉：`stop caveman`。

## 填 TODO

複製完 `CLAUDE.md` 至新專案後，補以下節：

- **專案概述**：目標、核心問題、產出物
- **技術棧**：語言、框架、函式庫
- **專案目錄結構**：`src/`、`tests/` 等
- **常用指令**：test / lint / format / run
- **程式碼規範**：專案特定禁令、型別提示、命名慣例
- **詳細架構指南**（可選）：`agent_docs/` 下各模組 md

## 維護

本範本更新後（例如 Copilot model 列表變、Gemini 版本升級），編輯此目錄再 commit。既有專案不會自動同步——需人工 diff。

## 依賴

- Claude Code CLI（含 `caveman` plugin）
- Gemini CLI (`gemini`)
- GitHub Copilot CLI (`copilot`)
- OpenSpec CLI (`openspec`，選用)
