---
name: copilot-delegation
description: Use when implementing coding tasks that can be delegated to GitHub Copilot CLI (GPT-5.4) for autonomous execution, then reviewed by Claude. Use for opsx:apply tasks, feature implementation, or when user says "delegate to copilot". Claude orchestrates and reviews; Copilot implements autonomously.
---

# Copilot Delegation

## Overview

**Claude = orchestrator + reviewer. Copilot CLI (GPT-5.4) = implementor.**

Claude 不實作，只做三件事：拆解任務、撰寫 prompt、review 輸出。

適配 GitHub Copilot CLI headless mode，搭配 GPT-5.4 與 `--autopilot` 自主執行模式。

## 委派協議

### Step 1：拆解任務

- 每個子任務給 Copilot 完整、self-contained context
- Copilot **不**繼承 Claude session context
- 獨立任務可並行委派（多個 Bash 呼叫）
- OpenSpec 任務：讀 tasks.md，逐一拆解為獨立 Copilot prompt

### Step 2：撰寫 Copilot prompt（XML-structured，GPT-5.4 最佳化）

```xml
<task>
具體目標。相關檔案：<path/to/file>
工作目錄：<absolute/path/to/project>
</task>
<constraints>
- 只修改指定檔案，不動其他程式碼
- 遵守本專案 CLAUDE.md 規範（型別提示、docstring、命名慣例等）
- 禁止 hardcode，透過設定檔取參數
</constraints>
<default_follow_through_policy>
繼續執行直至完成。例行判斷自行決策，不中斷詢問。
遇到測試失敗先自行診斷修正，再繼續。
</default_follow_through_policy>
<verification_loop>
實作完成後執行專案測試命令（詳見 CLAUDE.md「常用指令」）。
確認通過再回報結果。失敗則診斷修正後再測。
</verification_loop>
<compact_output_contract>
回報：改了哪些檔案、每個函式做了什麼、測試結果。
</compact_output_contract>
```

### Step 3：呼叫 Copilot CLI

```bash
# 標準任務（GPT-5.4，中層主力）
copilot -p "<prompt>" --model=gpt-5.4 --autopilot --allow-all -s

# Fallback：跨家族同層替代（Gemini Pro 429 時或 opsx 中層 fallback）
copilot -p "<prompt>" --model=claude-sonnet-4.6 --autopilot --allow-all -s
```

**flag 說明：**

| Flag | 作用 |
|---|---|
| `--model=gpt-5.4` | 使用 GPT-5.4（中層主力） |
| `--model=claude-sonnet-4.6` | 使用 Claude Sonnet 4.6（跨家族 fallback） |
| `--autopilot` | 自主模式，不中斷執行（等同 Gemini yolo） |
| `--allow-all` | 全部工具權限 |
| `-s` | silent：只輸出 agent response，便於 Claude parse |

**注意**：Copilot 不支援 Gemini 系列 model ID。若 `--model` 指定不存在者，Copilot 自動 fallback 至預設（`gpt-5.4`）並 warning。

### Step 4：Review + 整合 / 再分派

Review checklist（逐項確認）：
- [ ] 功能正確性（邏輯無誤、邊界條件處理）
- [ ] 遵守專案 CLAUDE.md 規範
- [ ] Type hints / docstring / 命名 符合專案要求
- [ ] 未超出指定範圍（沒有改不該改的檔案）
- [ ] 測試通過
- [ ] 無安全漏洞（injection、資料洩漏）

**整合**：所有項目通過 → 直接整合
**再分派**：任何項目不符 → 加具體 feedback 重新呼叫 Step 3

---

## OpenSpec 整合（opsx:apply 委派）

當執行 `opsx:apply` 時，改由 Copilot 實作：

### 職責分工

| 步驟 | 執行者 | 內容 |
|---|---|---|
| `opsx:ff` / `opsx:new` | Claude | 產生 proposal / design / specs / tasks.md |
| prompt 撰寫 | Claude | 讀 tasks.md，拆解為 self-contained Copilot prompt |
| `opsx:apply` 實作 | Copilot CLI | `--autopilot --allow-all -s` 自主執行 |
| `opsx:verify` | Claude | review Copilot 輸出 vs tasks.md checklist |
| `opsx:archive` | Claude | sync delta specs，歸檔 |

### opsx:apply 委派 prompt 模板

```xml
<task>
實作 OpenSpec change：<change-name>

Tasks.md 任務：
<貼上該 task 的完整描述>

相關規格（delta spec 節錄）：
<貼上 specs/<cap>/spec.md 關鍵段落>

工作目錄：<absolute/path/to/project>
相關檔案：<列出 tasks.md 中指定的檔案>
</task>
<constraints>
- 只修改 tasks.md 指定的檔案
- 遵守本專案 CLAUDE.md 規範（型別提示、docstring、命名慣例等）
- 禁止 hardcode，透過設定檔取參數
- 遵守專案特定禁令（詳見 CLAUDE.md「程式碼規範」）
</constraints>
<default_follow_through_policy>
完整實作 task，不中斷詢問。
測試失敗自行診斷修正後繼續。
</default_follow_through_policy>
<verification_loop>
實作後執行專案測試命令（詳見 CLAUDE.md「常用指令」）。
通過後回報。失敗則修正後再測，最多 3 輪。
</verification_loop>
<compact_output_contract>
回報：
1. 改了哪些檔案（具體行號範圍）
2. 每個新函式/類別的用途
3. 測試結果（通過/失敗，失敗列 error）
4. 任何無法完成的項目（含原因）
</compact_output_contract>
```

### 多 task 並行委派

tasks.md 中獨立 task（無相依性）可並行呼叫：

```bash
# 並行（在同一 Claude response 中發出多個 Bash 呼叫）
copilot -p "<task-1-prompt>" --model=gpt-5.4 --autopilot --allow-all -s
copilot -p "<task-2-prompt>" --model=gpt-5.4 --autopilot --allow-all -s
```

**注意**：有相依性的 task 必須序列執行（等前一個完成 review 後才繼續）。

---

## 安全規則

- **不自動修正** review 發現的問題，先回報給使用者確認
- Copilot 執行失敗 → 回報 stderr 原文，不自行補實作
- 回傳 Copilot stdout 原文，不重新詮釋或美化

## 常見錯誤

**❌ prompt 太模糊**：「implement feature extraction」
**✅ 具體**：「在 <path>/base.py 新增 speed_ratio 特徵，定義為 last_speed / avg_3_speed，加 type hints + docstring」

**❌ 不給 constraints**：Copilot 可能重構整個模組
**✅ 明確邊界**：`<constraints>只修改 base.py，不動 graph.py</constraints>`

**❌ 讓 Copilot 繼承對話 context**：在 prompt 中說「如上所述」
**✅ 每個 prompt 自給自足**：把必要 context 全寫進 `<task>` 裡

**❌ model ID 錯誤**：`gpt-5.4` 若失敗改用 `--model=auto`
