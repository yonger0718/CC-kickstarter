# CLAUDE.md

Claude Code (claude.ai/code) 專案通用工作規則。本檔為新專案起點範本，複製後依專案調整「專案概述」、「技術棧」、「目錄結構」等節。

## Skills 與 OpenSpec 工作流程

**所有任務預設使用 Skills 與 OpenSpec 功能。**

### 每次對話開始

- 先用 `Skill` 呼叫 `superpowers:using-superpowers`，確認可用 skill 清單。
- 1% 機率 skill 適用就**必須**呼叫。

### 新功能／修改需求

用 **OpenSpec（`opsx:*`）工作流程**，計畫與規格**必須存於 `openspec/changes/`**，禁存 `~/.claude/plans/`：

| 步驟 | 指令 | 說明 |
|---|---|---|
| 1 | `opsx:new` 或 `opsx:ff` | 建立新 change，產生所有 artifact（proposal / design / specs / tasks） |
| 2 | `opsx:apply` | 依 tasks 實作（委派外部 AI CLI） |
| 3 | `opsx:verify` | 驗證實作完整性 |
| 4 | `opsx:archive` | sync delta specs → 歸檔至 `openspec/changes/archive/YYYY-MM-DD-<name>/` |

#### OpenSpec 目錄結構

```
openspec/
├── changes/
│   ├── <change-name>/          # 進行中的 change
│   │   ├── proposal.md         # 為什麼做
│   │   ├── design.md           # 怎麼做
│   │   ├── specs/<cap>/spec.md # delta spec（需求規格）
│   │   └── tasks.md            # 實作任務清單
│   └── archive/
│       └── YYYY-MM-DD-<name>/  # 已完成並歸檔
└── specs/
    └── <capability>/spec.md    # 主要規格（sync 後更新）
```

#### 規則

- 禁用 `~/.claude/plans/` 存計畫
- 每個 change 的 delta spec archive 前必須 sync 到 `openspec/specs/`
- 多獨立任務優先 `superpowers:dispatching-parallel-agents` 並行
- 實作完成前呼叫 `superpowers:verification-before-completion` 確認驗證通過
- **`opsx:apply` 實作必須委派 Codex CLI（中層主力）或 Gemini CLI（大／小層主力），Claude 只拆解 tasks、撰寫 prompt、review 輸出**——層級判準詳見下方路由表

### 委派實作策略（Claude 不自行實作）

**Claude = orchestrator + reviewer。實作工作委派外部 AI CLI。**

#### 三層路由表（依任務規模選 agent）

| 層級 | 判準 | 通道 A（主） | 通道 B（同層 fallback） | 通道 C（降級） |
|---|---|---|---|---|
| **大** | 複雜推理、多檔協調、架構設計、新模組 | `gemini -m gemini-3.1-pro-preview` | `codex exec`（gpt-5.5 + effort high） | `gemini -m gemini-3-flash-preview` |
| **中** | feature impl、refactor、artifact 產出 | `codex exec`（gpt-5.5 + effort high） | `gemini -m gemini-3.1-pro-preview` | `codex exec -c model_reasoning_effort=medium` |
| **小** | test、script、docstring、型別、樣板 | `gemini -m gemini-3-flash-preview` | `codex exec -c model_reasoning_effort=low` | Claude 自為 |

#### Fallback 鏈規則

- **429 / 配額耗盡自動切換**：Gemini Pro 易觸 `RESOURCE_EXHAUSTED`，須偵測訊息後自動切通道 B，不人工介入。範本詳見 `codex-delegation` skill 的 Step 3b。Codex 觸發詞：`usage_limit|rate_limit|429|quota`。
- **Codex 內部 effort 退階**：Codex 預設 `gpt-5.5` + `effort high`（建議寫入 `~/.codex/config.toml`）；同層 fallback 走 `effort medium`，最末降級 `effort low`，model 統一 `gpt-5.5`，無需跨家族。`effort=minimal` 與 codex 內建 `image_gen`/`web_search` tool 衝突（會 400），禁用；ChatGPT 帳戶不支援 `gpt-5.3-codex-spark` model（須 OpenAI API key 帳戶才可用）。
- **Claude 自為為末策**：僅小任務降級時允許，大／中任務 fallback 鏈皆不含 Claude 實作。
- **Trust 與 sandbox**：將工作根目錄加入 `~/.codex/config.toml` 的 `[projects."<abs-path>"] trust_level = "trusted"`；Bash 一次性呼叫顯式加 `--dangerously-bypass-approvals-and-sandbox` 確保 yolo 行為穩定。

#### 委派 skill 對照

| 主 agent | 對應 skill |
|---|---|
| Codex CLI（gpt-5.5；effort high/medium/low 退階） | `codex-delegation` |
| Gemini CLI（Pro / Flash） | `gemini-delegation` |

#### 完整流程

```
Claude: opsx:ff → artifacts (proposal / design / specs / tasks.md)
Claude: 拆解 tasks.md → 判任務規模（大／中／小）→ 撰 self-contained prompt
委派 agent: 依路由表擇通道 A 執行；429 / 失敗自動切 B → C
Claude: opsx:verify → review 輸出
Claude: opsx:archive
```

### 常用 Skills 對照

| 情境 | Skill |
|---|---|
| 開始新功能或建立元件 | `superpowers:brainstorming` → `opsx:new` |
| 快速建立所有 artifacts | `opsx:ff` 或 `opsx:propose` |
| 依 tasks 委派實作（中層主力） | `codex-delegation` |
| 依 tasks 委派實作（大／小層主力） | `gemini-delegation` |
| 驗證實作完整性 | `opsx:verify` |
| 歸檔已完成 change | `opsx:archive` |
| 除錯或測試失敗 | `superpowers:systematic-debugging` |
| 完成開發分支 | `superpowers:finishing-a-development-branch` |
| 建立 commit | `commit-commands:commit` |
| 建立 PR | `commit-commands:commit-push-pr` |

## 語言

**一律繁體中文**回覆，含對話、註解、Docstring、commit message。變數與函式名稱維持英文。

## 通訊風格：Caveman Wenyan 模式

本專案預設啟用 `/caveman` 的 **wenyan** 模式，文言精煉、去贅字、保留全部技術內容。

- 每次 session 開啟自動啟動（由 `~/.config/caveman/config.json` 的 `defaultMode: "wenyan"` 控制）
- 手動切換其他強度：`/caveman lite`、`/caveman full`、`/caveman ultra`、`/caveman wenyan-lite`、`/caveman wenyan-ultra`
- 關閉：`stop caveman` 或 `normal mode`
- Code / commits / PRs / 安全警告 / 不可逆操作確認 → 恢復 normal 書寫

## 專案概述

> TODO: 填入本專案目標、核心問題、產出物。

## 技術棧

> TODO: 列本專案主要語言、框架、函式庫、測試工具、格式化工具。

## 專案目錄結構

> TODO: 依專案實際結構填寫。OpenSpec 目錄結構上方已列，沿用即可。

## 常用指令

> TODO: 列 test、lint、format、run 等命令。

## 程式碼規範

> TODO: 列本專案特定規範，例如：
> - 分離關注點
> - 禁止前瞻偏差（時序資料專案）
> - 型別提示與文件字串標準
> - 命名慣例

### 撰寫或修改程式碼前：查閱 Context7 文件

使用任何第三方套件 / framework / SDK / CLI 前，**必須先用 Context7 MCP 查閱最新文件**，確認 API 用法、參數名稱與回傳值。訓練資料可能落後。

流程：

1. 呼叫 `resolve-library-id` 取得 Context7 Library ID
2. 呼叫 `query-docs` 查詢 API 用法與範例
3. 確認後再撰寫或修改程式碼

## 詳細架構指南（漸進式揭露）

> TODO: 若專案大到需模組化指南，於 `agent_docs/` 建對應 md 並在此列表。
