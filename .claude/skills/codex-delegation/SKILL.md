---
name: codex-delegation
description: Use when implementing coding tasks that can be delegated to OpenAI Codex CLI (gpt-5.5；effort high/medium/low 退階) for autonomous execution, then reviewed by Claude. Use for opsx:apply tasks, feature implementation, or when user says "delegate to codex". Claude orchestrates and reviews; Codex implements autonomously via `codex exec`.
---

# Codex Delegation

## Overview

**Claude = orchestrator + reviewer. Codex CLI（gpt-5.5 預設）= implementor.**

Claude 不實作，只做三件事：拆解任務、撰寫 prompt、review 輸出。

採用 OpenAI Codex CLI 0.129+ 的 `codex exec` non-interactive 模式，搭配 `--dangerously-bypass-approvals-and-sandbox` 仿 Copilot autopilot 行為。Prompt 結構沿用 `codex:gpt-5-4-prompting` skill 的 XML block。

## 委派協議

### Step 1：拆解任務

- 每個子任務給 Codex 完整、self-contained context
- Codex **不**繼承 Claude session context
- 獨立任務可並行委派（多個 Bash 呼叫，各自寫到不同 `-o` 檔）
- OpenSpec 任務：讀 `tasks.md`，逐一拆解為獨立 Codex prompt

### Step 2：撰寫 Codex prompt（XML-structured，gpt-5.4/5.5 prompting 規範）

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
確認通過再回報結果。失敗則診斷修正後再測，最多 3 輪。
</verification_loop>
<compact_output_contract>
回報：改了哪些檔案（行號範圍）、每個函式做了什麼、測試結果。
</compact_output_contract>
```

### Step 3：呼叫 Codex CLI

預設 model 與 effort 由 `~/.codex/config.toml` 控制（建議 `model = "gpt-5.5"`、`model_reasoning_effort = "high"`）。Bash 一次性呼叫顯式加 `--dangerously-bypass-approvals-and-sandbox` 確保 yolo 行為穩定。新專案首次跑前先以 `codex login` 認證，並把工作根目錄加入 `~/.codex/config.toml` 的 `[projects."<abs-path>"] trust_level = "trusted"`。

```bash
# 主通道：中／大任務（沿用 config 預設 gpt-5.5 + effort high）
codex exec \
  --dangerously-bypass-approvals-and-sandbox \
  -C <absolute/path/to/project> \
  -o /tmp/codex-last-$$.txt \
  "<XML prompt>"

# 中任務同層 fallback（effort medium，model 沿用 gpt-5.5）
codex exec \
  -c model_reasoning_effort=medium \
  --dangerously-bypass-approvals-and-sandbox \
  -C <absolute/path/to/project> \
  -o /tmp/codex-last-$$.txt \
  "<XML prompt>"

# 小任務 fallback（effort low，model 沿用 gpt-5.5）
codex exec \
  -c model_reasoning_effort=low \
  --dangerously-bypass-approvals-and-sandbox \
  -C <absolute/path/to/project> \
  -o /tmp/codex-last-$$.txt \
  "<XML prompt>"
```

**flag 說明（codex 0.129.0 官方）：**

| Flag | 作用 |
|---|---|
| `-m, --model <ID>` | 覆蓋 config 預設模型 |
| `-c key=value` | 覆蓋任意 config（如 `model_reasoning_effort=medium`） |
| `--dangerously-bypass-approvals-and-sandbox` | 跳過所有批准與 sandbox（仿 Copilot `--autopilot --allow-all`） |
| `-C, --cd <DIR>` | 工作目錄 |
| `-o, --output-last-message <FILE>` | 把最終訊息寫檔，便 Claude 後續 parse |
| `--json` | JSONL 事件流（除錯用） |
| `--skip-git-repo-check` | 工作目錄非 git repo 時加上 |
| `--ephemeral` | 不持久化 session |

### Step 3b：Codex 配額耗盡 / 失敗自動 fallback

Codex 配額耗盡訊息以 `usage_limit|rate_limit|429|quota` 為觸發詞。偵測後切同層通道 B（Gemini Pro 或同層 Codex 退階）。

```bash
# 注意：呼叫方若已 set -e / pipefail，pipeline 中的非零退出（含 429）會立即中止腳本，
# 使 grep 永遠不跑。範本以 `|| true` 吞 pipeline 退出碼，交由後續 grep 判定；
# 並暫時解除 pipefail，避免 tee 的 SIGPIPE 影響判斷。
OUT=/tmp/codex-delegation-$$.out
LAST=/tmp/codex-last-$$.txt
set +o pipefail 2>/dev/null || true

codex exec --dangerously-bypass-approvals-and-sandbox \
  -C "$PWD" -o "$LAST" \
  "<prompt>" 2>&1 | tee "$OUT" || true

if grep -qiE "usage_limit|rate_limit|429|quota" "$OUT"; then
  echo "[fallback] Codex 主通道 429 → 切 Gemini Pro"
  gemini -p "<prompt>" -m gemini-3.1-pro-preview --approval-mode=yolo 2>&1 | tee "$OUT" || true
  if grep -qiE "RESOURCE_EXHAUSTED|quota|rate limit" "$OUT"; then
    echo "[fallback] Gemini 亦失敗 → 降級 Codex effort low"
    codex exec -c model_reasoning_effort=low \
      --dangerously-bypass-approvals-and-sandbox \
      -C "$PWD" "<prompt>"
  fi
fi
```

**Codex 模型清單（0.129.0，2026-05 實測）：**

| Model ID | 帳戶相容性 | 備註 |
|---|---|---|
| `gpt-5.5` | ✅ ChatGPT / API key | 預設主力，本範本統一用此 model 配 effort high/medium/low 退階 |
| `gpt-5.4` | ✅ ChatGPT / API key | model_migrations 升級目標 |
| `gpt-5.3-codex-spark`（alias `spark`） | ❌ ChatGPT 不支援；僅 API key 帳戶 | 2026-05-08 實測 ChatGPT 帳戶呼叫會 400 `model is not supported when using Codex with a ChatGPT account` |
| `gpt-5.4-mini`、`gpt-5-mini` | 視帳戶而定 | 極輕量備用 |

`[notice.model_migrations]` 已自動遷移：`gpt-5.2-codex → gpt-5.3-codex → gpt-5.4`，舊 ID 仍可用但會自動轉新。

**effort 等級限制（2026-05-08 實測）：**

| effort | 可用？ | 備註 |
|---|---|---|
| `xhigh` / `high` / `medium` / `low` | ✅ | 正常運作 |
| `minimal` | ⚠️ 與內建 `image_gen` / `web_search` tools 衝突 | API 回 400 `cannot be used with reasoning.effort 'minimal'`；除非顯式禁用該批 tools，否則不要用 |
| `none` | 文件列為合法，未測 | — |

### Step 4：Review + 整合 / 再分派

讀取 `-o` 指定的最終訊息檔（`/tmp/codex-last-*.txt`）並逐項驗證：

Review checklist：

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

當執行 `opsx:apply` 時，改由 Codex 實作：

### 職責分工

| 步驟 | 執行者 | 內容 |
|---|---|---|
| `opsx:ff` / `opsx:new` | Claude | 產生 proposal / design / specs / tasks.md |
| prompt 撰寫 | Claude | 讀 tasks.md，拆解為 self-contained Codex prompt |
| `opsx:apply` 實作 | Codex CLI | `codex exec --dangerously-bypass-approvals-and-sandbox` 自主執行 |
| `opsx:verify` | Claude | review Codex 輸出 vs tasks.md checklist |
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

tasks.md 中獨立 task（無相依性）可並行呼叫；同一 Claude response 發出多個 Bash 呼叫，每呼叫獨立 `-o` 輸出檔：

```bash
codex exec --dangerously-bypass-approvals-and-sandbox \
  -C <absolute/path/to/project> \
  -o /tmp/codex-last-task1.txt \
  "<task-1-prompt>"

codex exec --dangerously-bypass-approvals-and-sandbox \
  -C <absolute/path/to/project> \
  -o /tmp/codex-last-task2.txt \
  "<task-2-prompt>"
```

**注意**：有相依性的 task 必須序列執行（等前一個完成 review 後才繼續）。

---

## 安全規則

- **不自動修正** review 發現的問題，先回報給使用者確認
- Codex 執行失敗 → 回報 stderr 原文與 `-o` 檔內容，不自行補實作
- 回傳 Codex stdout 原文（或 `-o` 最終訊息），不重新詮釋或美化
- `--dangerously-bypass-approvals-and-sandbox` 名稱顯示其風險：僅在已 `trust_level = "trusted"` 的工作目錄使用；對未 trusted 路徑改用 `-s workspace-write` 並接受互動批准

## 常見錯誤

**❌ 用了不存在的 flag**：`--full-auto`、`--autopilot`、`--allow-all` — 這些是 Copilot/Gemini 旗標，Codex 沒有
**✅ 正解**：`--dangerously-bypass-approvals-and-sandbox`

**❌ effort 當 flag 傳**：`codex exec --effort high` — 不存在
**✅ 正解**：`codex exec -c model_reasoning_effort=high`

**❌ prompt 太模糊**：「implement feature extraction」
**✅ 具體**：「在 <path>/base.py 新增 speed_ratio 特徵，定義為 last_speed / avg_3_speed，加 type hints + docstring」

**❌ 不給 constraints**：Codex 可能重構整個模組
**✅ 明確邊界**：`<constraints>只修改 base.py，不動 graph.py</constraints>`

**❌ 讓 Codex 繼承對話 context**：在 prompt 中說「如上所述」
**✅ 每個 prompt 自給自足**：把必要 context 全寫進 `<task>` 裡

**❌ 工作目錄非 git repo 卻不加 flag**：codex 會拒
**✅ 加 `--skip-git-repo-check`** 或先 `cd` 至 repo
