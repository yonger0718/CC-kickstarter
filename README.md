# Kickstarter — Claude / Codex / Gemini 專案起點

新專案共用之 agent 規則入口、OpenSpec 骨架、local skills、Caveman Wenyan 預設模式。重點非語言樣板，乃先接 **OpenSpec / caveman / agent instructions**。

## 內容

```
kickstarter/
├── CLAUDE.md                               # Claude Code 規則入口
├── AGENTS.md                               # Codex 規則入口
├── GEMINI.md                               # Gemini 規則入口
├── README.md                               # 本檔
├── setup.sh                                # 一鍵套用至新專案
├── .agents/
│   └── skills/                             # local skills（含 caveman 系列）
├── skills-lock.json                        # local skills 鎖定資訊
├── .claude/
│   ├── settings.json                       # team-shared permission allowlist（個人 override 另存 settings.local.json）
│   └── skills/
│       ├── gemini-delegation/SKILL.md      # Gemini CLI 委派協議（含 429 fallback）
│       └── codex-delegation/SKILL.md       # Codex CLI 委派協議（codex exec one-shot）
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

1. 複製 `CLAUDE.md` / `AGENTS.md` / `GEMINI.md`
2. 複製 `.claude/` / `.agents/` / `skills-lock.json` / `openspec/`
3. 寫 `~/.config/caveman/config.json`（`defaultMode: "wenyan"`）啟全局 Caveman Wenyan 預設模式

## 手動套用（不跑 setup.sh）

```bash
cp /mnt/d/Coding/Project/kickstarter/CLAUDE.md ./CLAUDE.md
cp /mnt/d/Coding/Project/kickstarter/AGENTS.md ./AGENTS.md
cp /mnt/d/Coding/Project/kickstarter/GEMINI.md ./GEMINI.md
cp -r /mnt/d/Coding/Project/kickstarter/.claude ./
cp -r /mnt/d/Coding/Project/kickstarter/.agents ./
cp /mnt/d/Coding/Project/kickstarter/skills-lock.json ./skills-lock.json
cp -r /mnt/d/Coding/Project/kickstarter/openspec ./
CAVEMAN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/caveman"
mkdir -p "$CAVEMAN_DIR"
echo '{"defaultMode": "wenyan"}' > "$CAVEMAN_DIR/config.json"
```

## 各 agent 對應入口

| Agent | 入口檔 |
|---|---|
| Claude Code | `CLAUDE.md` |
| OpenAI Codex | `AGENTS.md` |
| Gemini CLI | `GEMINI.md` |

`AGENTS.md` / `GEMINI.md` 僅載最小必要：**Skills 使用順序、OpenSpec 工作流、caveman / local skills 說明、繁中回覆規則**。

## 核心內容摘要

### 三層委派路由表

| 層級 | 通道 A（主） | 通道 B（fallback） | 通道 C（降級） |
|---|---|---|---|
| 大 | `gemini -m gemini-3.1-pro-preview` | `codex exec`（gpt-5.5 + effort high） | `gemini -m gemini-3-flash-preview` |
| 中 | `codex exec`（gpt-5.5 + effort high） | `gemini -m gemini-3.1-pro-preview` | `codex exec -c model_reasoning_effort=medium` |
| 小 | `gemini -m gemini-3-flash-preview` | `codex exec -c model_reasoning_effort=low` | Claude 自為 |

Gemini Pro 易 429 → 自動切 Codex（gpt-5.5 / effort high），詳 `codex-delegation` skill Step 3b。Codex 觸發詞：`usage_limit|rate_limit|429|quota`。

### OpenSpec 流程

```
opsx:ff → artifacts → 委派 Codex/Gemini 實作 → opsx:verify → opsx:archive
```

### Caveman Wenyan / Local skills

setup.sh 寫 `~/.config/caveman/config.json`：

```json
{"defaultMode": "wenyan"}
```

session 啟動，caveman plugin 讀此 config，自動入 wenyan。切換：`/caveman lite|full|ultra|wenyan-lite|wenyan-ultra`。關：`stop caveman`。

另，repo 內 `.agents/skills/` 與 `skills-lock.json` 存 local skills（現含 caveman 系列），Claude / Codex / Gemini 共用同組 skill。

## 填 TODO

複 agent 入口檔（`CLAUDE.md` / `AGENTS.md` / `GEMINI.md`）至新專案後，補下列：

- **專案概述**：目標、核心問題、產出物
- **技術棧**：語言、框架、函式庫
- **專案目錄結構**：`src/`、`tests/` 等
- **常用指令**：test / lint / format / run
- **程式碼規範**：專案特定禁令、型別提示、命名慣例
- **詳細架構指南**（可選）：`agent_docs/` 下各模組 md

## 維護

本範本更新後（如 OpenSpec 命令、Codex/Gemini skill 用法、caveman skill 清單變動），編此目錄再 commit。既有專案不自動同步——須人工 diff。

## 依賴

- Claude Code CLI（含 `caveman` plugin）
- Gemini CLI (`gemini`)
- OpenAI Codex CLI (`codex`，0.129+)
- OpenSpec CLI (`openspec`，選用)