# GEMINI.md

**Gemini CLI** 專案通用工作規則。

## Skills 與 OpenSpec

### 每次對話開始

- `activate_skill` tool 啟 `using-superpowers`（Gemini CLI 語法）
- 1% 機率 skill 適用，先啟 skill 再做他事

### 新功能／修改需求

用 **OpenSpec（`opsx:*`）工作流程**，變更 artifact 存 `openspec/changes/`。

| 階段 | 指令 | 用途 |
|---|---|---|
| propose | `/opsx:propose <name>` | 建 proposal / design / tasks |
| apply | `/opsx:apply [name]` | 依 tasks 實作 |
| verify | `/opsx:verify [name]` | 驗證 |
| archive | `/opsx:archive [name]` | 完成後歸檔 |
| new | `/opsx:new <name>` | 需細粒度 artifact 控制時才用 |

### 規則

- 計畫規格勿置 `docs/superpowers/`
- `/opsx:propose` 為預設起點
- `/opsx:verify` 過後方 archive

## Local skills

此專案 local skills 置 `.agents/skills/`，含 caveman 系列。Gemini 環境支援 local/custom skills 者，優先此版。

## Caveman

環境已裝 caveman，預設用 `wenyan` 風；遇安全警告、不可逆操作、commit/PR 內容改正常書寫。

## 語言

一律 **台灣繁體中文** 回覆；程式碼識別字維持英文。