# AGENTS.md

供 **GitHub Copilot / Codex / 其他讀 `AGENTS.md` 之 agent** 用，專案通用規則。

## Skills 與 OpenSpec

**任務預設先 Skills，後 OpenSpec。**

### 每次對話開始

- 以 `skill` tool 載 `using-superpowers`（Copilot CLI 語法）
- 1% 機率 skill 適用，即先用

### 新功能／修改

用 **OpenSpec（`opsx:*`）**，規格任務存 `openspec/changes/`，勿存 `docs/superpowers/`。

| 步驟 | 指令 | 說明 |
|---|---|---|
| 1 | `/opsx:propose <name>` | 優先，速建 proposal / design / tasks |
| 2 | `/opsx:apply [name]` | 依 tasks 實作 |
| 3 | `/opsx:verify [name]` | 驗實作完整 |
| 4 | `/opsx:archive [name]` | 完成歸檔 |
| 5 | `/opsx:new <name>` | 僅需逐步控 artifact 時用 |

### 規則

- 每 user-facing feature 或 non-trivial fix 先 `/opsx:propose`
- tasks 畢即標 `- [x]`
- archive 前先 `/opsx:verify`
- change artifacts 置 `openspec/changes/<name>/`

## Caveman

本 kickstarter 含下列 skills（`.agents/skills/`）：

- `caveman` — 主 skill，wenyan 等風格
- `caveman-commit` — commit 訊息格式
- `caveman-review` — PR review 風格
- `caveman-compress` — 壓縮輸出
- `caveman-help` — 指令說明
- `compress` — 通用壓縮

用時以 `skill <name>` 載入。

預設風格可用 `wenyan`／精簡；遇安全警告、不可逆操作、commit/PR，改正常書寫。

## 語言

一律 **台灣繁體中文** 回覆；程式碼識別字維持英文。