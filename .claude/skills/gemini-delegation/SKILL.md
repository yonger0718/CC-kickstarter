---
name: gemini-delegation
description: Use when implementing coding tasks that can be delegated to Gemini CLI for execution, then reviewed by Claude. Use when user says "let gemini implement", "delegate to gemini", or when a task has clear subtasks suitable for Gemini execution with Claude review.
---

# Gemini Delegation

## Overview

**Claude = orchestrator + reviewer. Gemini = implementor.**

Claude 不實作，只做三件事：拆解任務、撰寫 prompt、review 輸出。

參考自 [codex forwarder pattern](https://github.com/openai/codex-plugin-cc)，適配 Gemini CLI headless mode。

## 委派協議

### Step 1：拆解任務

- 每個子任務給 Gemini 完整、self-contained context
- Gemini **不**繼承 Claude session context
- 獨立任務可並行委派（多個 Bash 呼叫）

### Step 2：撰寫 Gemini prompt（XML-structured）

```xml
<task>
具體目標。相關檔案：<path/to/file>
</task>
<constraints>
- 只修改指定檔案，不動其他程式碼
- 遵守本專案 CLAUDE.md 規範（型別提示、docstring、命名慣例等）
- 禁止 hardcode，透過設定檔取參數
</constraints>
<output_contract>
回報：改了哪些檔案、每個函式做了什麼、遇到什麼問題
</output_contract>
```

### Step 3：呼叫 Gemini CLI

```bash
# 複雜任務 — 新功能、複雜邏輯
gemini -p "<prompt>" -m gemini-3.1-pro-preview --approval-mode=yolo

# 簡單任務 — 格式修改、重複性工作
gemini -p "<prompt>" -m gemini-3-flash-preview --approval-mode=yolo
```

**model 選擇：**

| 任務類型 | Model |
|---|---|
| 新功能、複雜邏輯、架構設計 | `gemini-3.1-pro-preview` |
| 簡單修改、格式調整、重複性任務 | `gemini-3-flash-preview` |

### Step 3b：429 / 配額耗盡 fallback

Gemini Pro 配額易觸 429（`RESOURCE_EXHAUSTED`、`quota`、`rate limit` 等訊息）。遇之即切 Copilot 通道，不人工介入。

**三層 fallback 鏈：**

| 層級 | 通道 A（主） | 通道 B（同層 fallback） | 通道 C（降級） |
|---|---|---|---|
| 大／複雜推理 | `gemini -m gemini-3.1-pro-preview` | `copilot --model gpt-5.4` | `gemini -m gemini-3-flash-preview` |
| 中／implementation | `copilot --model gpt-5.4`（詳見 `copilot-delegation`） | `gemini -m gemini-3.1-pro-preview` | `copilot --model claude-sonnet-4.6` |
| 小／樣板 | `gemini -m gemini-3-flash-preview` | `copilot --model claude-sonnet-4.6` | 直 Claude 自為 |

**Copilot CLI 已知限制：** 不支援 Gemini 系列 model ID，僅 GPT / Claude 家族。故 Gemini 通道 fallback 必跨家族。

**自動偵測 + 切換範本（大任務）：**

```bash
# 注意：若呼叫方已 set -e / pipefail，pipeline 中的非零退出（含 429）會立即中止腳本，
# 使 grep 永遠不跑。範本以 `|| true` 吞 pipeline 退出碼，交由後續 grep 判定；
# 並暫時解除 pipefail，避免 tee 的 SIGPIPE 影響判斷。
OUT=/tmp/gemini-delegation-$$.out
set +o pipefail 2>/dev/null || true

gemini -p "<prompt>" -m gemini-3.1-pro-preview --approval-mode=yolo 2>&1 | tee "$OUT" || true
if grep -qE "429|RESOURCE_EXHAUSTED|quota|rate limit" "$OUT"; then
  echo "[fallback] Gemini Pro 429 → 切 Copilot GPT-5.4"
  copilot -p "<prompt>" --model gpt-5.4 --autopilot --allow-all -s 2>&1 | tee "$OUT" || true
  if grep -qE "429|quota|rate limit|unavailable" "$OUT"; then
    echo "[fallback] Copilot 亦失敗 → 降級 Gemini Flash"
    gemini -p "<prompt>" -m gemini-3-flash-preview --approval-mode=yolo
  fi
fi
```

**Model ID 正確性：** Copilot 支援之 model 列表（2026-04 實測）：`gpt-5.4`, `gpt-5.3-codex`, `gpt-5.2`, `gpt-5.4-mini`, `gpt-5-mini`, `gpt-4.1`, `claude-sonnet-4.6`, `claude-sonnet-4.5`, `claude-haiku-4.5`, `claude-sonnet-4`。若 `--model` 指定不存在者，Copilot 自動 fallback 至預設（`gpt-5.4`）。

### Step 4：Review + 整合 / 再分派

Review checklist（逐項確認）：
- [ ] 功能正確性（邏輯無誤、邊界條件處理）
- [ ] 遵守專案 CLAUDE.md 規範
- [ ] Type hints / docstring / 命名 符合專案要求
- [ ] 未超出指定範圍（沒有改不該改的檔案）
- [ ] 無安全漏洞（injection、資料洩漏）

**整合**：所有項目通過 → 直接整合
**再分派**：任何項目不符 → 加具體 feedback 重新呼叫 Step 3

## 安全規則

- **不自動修正** review 發現的問題，先回報給使用者確認
- Gemini 執行失敗 → 回報 stderr，不自行補實作
- 回傳 Gemini stdout 原文，不重新詮釋或美化

## 常見錯誤

**❌ prompt 太模糊**：「fix the feature extraction」
**✅ 具體**：「在 <path>/base.py 新增 speed_ratio 特徵，定義為 last_speed / avg_3_speed」

**❌ 不給 constraints**：Gemini 可能重構整個模組
**✅ 明確邊界**：`<constraints>只修改 base.py，不動 graph.py 或 market.py</constraints>`

**❌ 讓 Gemini 繼承對話 context**：在 prompt 中說「如上所述」
**✅ 每個 prompt 自給自足**：把必要 context 全寫進 `<task>` 裡
