---
name: external-agent-dispatch
description: Use for any substantive user task that can be offloaded to an external AI app on this Windows machine — documents, research, code changes, file processing, PPT/Excel, data analysis — even when the user does not name Trae, WorkBuddy, or Doubao. DSH routes to the best available external model (Kuka-T, Hy4 flash, DeepSeek-V4.1-Flash, or MiniMax-M4 when the task is hard), drives the GUI with keyboard and mouse, and supervises progress. Skip trivial Q&A, DSH configuration, and tasks that need DSH-native tools.
---

# External agent dispatch (keyboard/mouse)

When the `dsh-agent-dispatch` plugin is enabled, this skill applies **automatically to every substantive user task** — do not wait for the user to say “dispatch”, “delegate”, or name Trae / WorkBuddy / Doubao. Only trivial conversation and DSH self-configuration / plugin-management tasks stay in DSH.

The plugin's model-tier switches (免费档 / DeepSeek-V4.1-Flash / MiniMax-M4, multi-select) control which tiers are allowed. The active policy appended at the end of this skill body says whether one tier is fixed or several are enabled for difficulty-based auto-selection; obey it over the default order below.

## Task decomposition and subagent judgment

Before dispatching, decide whether the task should be split:

- Split when there are **two or more independent deliverables**, or the task is expected to run **more than ~10 minutes**, produce more than ~5k tokens of output, or span several unrelated file groups.
- Write a small task list in the task working directory (`tasks.md` or `plan.json`) with one row per subtask: id, deliverable, app, model, status.
- For each subtask, choose **external** when it is self-contained, GUI-executable work with a clear output (writing, research, a bounded code edit, a spreadsheet/PPT). Choose **DSH-native** when it needs DSH's own tools, plugin/profile management, or long interactive debugging.
- Dispatch external subtasks **one at a time** — there is one mouse. Update the queue between them.
- DSH subagents may be used for independent analysis or verification that does not need the GUI. Do **not** spawn a DSH subagent just to click the GUI.
- If an external subtask fails twice, take it back into DSH and record why.

## Routing policy

If only one tier is enabled, use it fixed and do not upgrade. If several tiers are enabled, use the difficulty-based order below **within the enabled set only**. If none is enabled, do not dispatch.

1. **Free tier first.**
   - Trae → **Kuka-T** (`限时免费`, 0.00x). Prefer Trae for code, repository, file-editing, and engineering tasks.
   - WorkBuddy → **Hy4 flash** (shows `Hy4 flash`, consumption 0). Prefer WorkBuddy for documents, research, office files, PPT/Excel, and general writing.
   - Both free: choose by task type; alternate when both fit.
2. **Paid standard tier — DeepSeek-V4.1-Flash.** Use on Trae, WorkBuddy, or Doubao — whichever still has credits or visibly more credits. Best default paid choice for medium tasks and high-volume work.
3. **Paid heavy tier — MiniMax-M4, where available.** Use for genuinely hard tasks: long-horizon multi-step coding, large-repo refactors, complex debugging, 3D/game/engineering work, deep research, or when DS4.1Flash has failed. MiniMax-M4 is flagship-class but roughly 2.5–5× the official price of DS4.1Flash, and WorkBuddy lists it at `0.35x` credits (vs DS4.1Flash `0.11x`); its context may default to 300K, so set it to **1M** before execution. Do **not** use it for simple or medium tasks. Trae and Doubao also carry M4 lower in their model lists — scroll down to find it. If the current platform does not list MiniMax-M4, use another platform that does; otherwise fall back to DS4.1Flash.
4. **Task difficulty routing.**
   - Simple: short answer, single file, format conversion, light editing → free tier (Kuka-T / Hy4 flash).
   - Medium: multi-file changes, ordinary analysis, reports, PPT/Excel → DeepSeek-V4.1-Flash.
   - Hard: >30 minutes of multi-step tool use, complex repo/debugging, 3D/game/engineering, very long context, or repeated DS4.1Flash failures → MiniMax-M4.
   - **Cross-platform price snapshot (2026-12-08):** Kuka-T only on Trae (0.00x); Hy4 flash only on WorkBuddy (0.00x); DeepSeek-V4.1-Flash on Doubao 0.01x limited-time, WorkBuddy 0.11x, Trae 0.12x; MiniMax-M4 on WorkBuddy 0.35x, Trae 0.37x, Doubao 0.38x. Prefer the cheaper platform when the task fits.
5. **Fallback to DSH.** If **all three** platforms (Trae, WorkBuddy, Doubao) have no credits left **and** both free models (Kuka-T, Hy4 flash) have hit their daily limits, stop dispatching and continue the work inside DSH — main thread for judgment, subagents on `codearts/deepseek-v4.1-flash-1017` (0.18x) for grunt work. Tell the user the external quota is exhausted and that DSH has taken over.
6. If only one app is unavailable or throttled, try the other platform first; only fall back to DSH when every external route is exhausted.

## Hard safety rules

- **Never type while the user is typing.** Check the DSH input box and foreground window first. If a draft or IME candidate is present, stop and wait.
- **One app at a time.** There is one mouse and one keyboard. Dispatch to one app, let it run, then switch.
- **Never click destructive or account-level controls:** delete, uninstall, upgrade, purchase, publish, logout, clear conversation, reset, or settings that change defaults. Stay in the task composer.
- **Verify before sending:** screenshot must show the correct app, the intended model label, and the full prompt text in the input box.
- **Do not touch user conversations.** Always click `新建任务` (new task) instead of typing into an existing thread.
- **Never read aloud or transmit API keys.** WorkBuddy stores plaintext API keys in `~/.workbuddy/models.json`; treat that file as secret.
- **No parallel GUI dispatch.** Sequence the apps; the other app can keep running its own task in the background.

## Preflight

Run the helper and check integrity level:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
. "<skill-base>\scripts\ui_helper.ps1"
Test-UiAutomation
```

`Low` integrity cannot send input to normal windows. `Medium` or higher is required. If it reports `Low`, stop and tell the user that DSH needs full access for this mode.

Find windows:

```powershell
Get-AppWindow -Process 'WorkBuddy-app'
Get-AppWindow -Process 'Trae CN'
Get-AppWindow -Process 'Doubao'
```

Window titles vary (`WorkBuddy`, project name for Trae, `豆包` for Doubao). Match process first, then class `Chrome_WidgetWin_1`. A minimized window has `X = -32000`; call `Show-AppWindow` to restore it.

## Two-phase dispatch (mandatory for every external task)

Every task sent to Trae, WorkBuddy, or Doubao must go through **plan → review → execution**. Never let the external agent execute on the first message.

1. **Plan only.** Create `<task>/plan.md` and send a first message like:
   `你是执行方。现在只做方案，不要修改文件、不要执行命令。任务：<task>。输入：<paths>。输出要求：<...>。请给出：1) 执行步骤；2) 需要读写哪些文件/目录；3) 需要哪些权限或命令；4) 预计产出与验收标准；5) 风险与不确定点。等我回复“批准”后再执行。`
2. **Review the plan.** Read the plan and check: scope matches, file paths are inside the task working directory, no destructive actions, steps are concrete, acceptance criteria are testable. If not acceptable, send `方案需要修改：<具体问题>` and get a revised plan. Save the approved plan to `plan.md` and set `status: "approved"` in `external-dispatch.json`.
3. **Execute.** Only after approval, send in the same thread: `方案已批准。请严格按该方案执行，结果写到 output/，不要超出范围。` Then start the 30-minute monitoring in the next section. If the app starts executing before approval, stop it immediately and restart with a plan-only message.

## WorkBuddy procedure

Default window size ~1297×752. Coordinates are percentages of the current window (see `references/app-profiles.md`).

1. `$wb = Focus-App -Process 'WorkBuddy-app'`; wait 0.5 s.
2. `Click-AppPercent -Window $wb -XPercent 5.40 -YPercent 15.82` → `新建任务`. Wait 1 s.
3. **Select the model.** Click the model chip (`78.64, 48.14`) and screenshot the dropdown. Choose `Hy4 flash` for free tasks, `DeepSeek-V4.1-Flash` for medium tasks, or `MiniMax-M4` (0.35x) for hard tasks. Scroll the model list down if the target row is not visible. Confirm the chip reads the chosen model.
4. **Set the context window after the plan reply.** A brand-new task has no context ring until its first message. After the plan reply, click the small context-usage ring left of the model chip (`75.41, 90.82`) and drag/click the **rightmost** tier: `960K 上下文·超长` for Hy4 flash, `1M 上下文·超长` / `1000.0K` for MiniMax-M4. Close the panel by clicking outside. Do this before approving execution.
5. **Plan phase.** Click the composer (`45.34, 37.50`), send the plan-only prompt from “Two-phase dispatch”. Wait 60–90 s, capture with `Save-AppWindow`, and read the plan.
6. **Review.** If the plan is not acceptable, send a revision request and repeat. If acceptable, send the execution message in the same thread.
7. **Execute.** Screenshot to verify the model chip and execution prompt; click send (`89.51, 48.14`); then start the 30-minute monitoring. If the reply contains a quota/limit error, switch to the next tier and log it.

## Trae procedure

Default window ~1440×900. Coordinates are percentages of the current window.

1. `$trae = Focus-App -Process 'Trae CN'`; wait 0.5 s.
2. `Click-AppPercent -Window $trae -XPercent 6.39 -YPercent 8.00` → `新建任务`. Wait 1 s.
3. **Select the model.** Click the model button (`75.69, 51.44`), screenshot the dropdown, and **scroll inside it** (`69.44, 83.33`) to find `MiniMax-M4` near the bottom, above `添加模型`. Choose `Kuka-T 限时免费 0.00x` for free tasks or `MiniMax-M4` for hard tasks; confirm the button label.
4. **Plan phase.** Click the composer (`59.03, 47.78`), send the plan-only prompt from “Two-phase dispatch”. Wait 60–90 s, capture with `Save-AppWindow`, and read the plan.
5. **Review.** If not acceptable, send a revision request and repeat. If acceptable, send the execution message in the same thread.
6. **Execute.** Screenshot to verify the model button and prompt; click send (`86.81, 51.44`) or press `Enter`; then start the 30-minute monitoring.
7. Do not run Trae commands that require approvals without the user's confirmation.

## Doubao procedure

`豆包` uses process `Doubao`, window `豆包`, in the `工作` tab. Coordinates are percentages of the current window.

1. `$db = Focus-App -Process 'Doubao'`; wait 0.5 s. Ensure the `工作` tab is active.
2. Click `新工作任务` (`5.14, 14.97`) or use the current task composer.
3. **Select the model.** Click the model button (`82.23, 93.64`), screenshot, and **scroll down** inside the dropdown (`88.11, 77.68`) to find `MiniMax M4` (0.38x) or `DeepSeek V4.1 Flash` (0.01x). Confirm the selection.
4. **Plan phase.** Click the composer (`58.74, 84.75`), send the plan-only prompt from “Two-phase dispatch”. Wait 60–90 s, capture with `Save-AppWindow`, and read the plan.
5. **Review.** If not acceptable, send a revision request and repeat. If acceptable, send the execution message in the same thread.
6. **Execute.** Verify the model label and prompt; press `Enter` to send; then start the 30-minute monitoring.

## Monitoring, approvals, and loop recovery

This section applies to **every task dispatched to Trae, WorkBuddy, or Doubao** — not to DSH subagents.

### 1. Give the task a working directory

Before sending, create a task folder:

```
<workspace>/.dsh/external-tasks/<yyyyMMdd-HHmm>-<slug>/
  task.md
  input/
  output/
```

Put the absolute path in the prompt: `工作目录：<path>；输入文件在 input/，请把结果写到 output/。` For Trae, open that folder as the project first. For WorkBuddy, use its project/group selector if available; otherwise the prompt's absolute path is the contract.

Record the dispatch in `<workspace>/.dsh/external-dispatch.json`:
`{ "app": "...", "model": "...", "task": "...", "workingDir": "...", "planPath": "...", "dispatchedAt": "...", "lastCheckAt": "...", "status": "planning" }`
Use `status`: `planning` → `approved` → `running` → `done` / `stuck` / `limit`.

### 2. Check every 30 minutes — no fixed time limit

Do **not** put a 10-minute cap on external tasks. Keep monitoring until the task finishes, is confirmed stuck after a nudge, the user says stop, or all quota is exhausted.

Every 30 minutes:

1. Scan the working directory recursively for files newer than `lastCheckAt`:
   ```powershell
   Get-DirectoryChanges -Path $dir -Since $lastCheckAt
   ```
2. **If `Changed > 0`:** files are landing. Update `lastCheckAt`, do nothing else, and keep the task running.
3. **If `Changed = 0` for a full 30-minute window:** go to the app window and inspect (use `Save-AppCrop` on the status/last-message area, not a full screenshot if possible):
   - **Permission dialog visible** → judge and click it (see section 3), then update `lastCheckAt` and continue.
   - **No dialog, task still running normally with recent thinking/status changes** → leave it alone; next check in 30 minutes.
   - **Stuck or looping** (same status/thought through the whole window, repeated command/tool call, no new files): click the stop/square button (WorkBuddy relative `1161, 362`; Trae relative `1172, 841`), send the nudge `先停一下，检查当前进度，跳过卡住的步骤或换个方法，继续完成剩余任务。`, then resume 30-minute monitoring.
   - **Finished** (answer visible, output files landed): stop monitoring, read the final result, verify `output/`, set `status: "done"`, and continue the main task.

### 3. Permission requests

- **Default approve** when the action is inside the task scope: reading `input/`, writing `output/`, or a normal command needed by the task.
- **Deny** deletes/overwrites of unrelated files, system or registry changes, credential/API-key access, purchases, uninstalls, shutdowns, or network uploads. If ambiguous or high-impact, stop and ask the user in DSH.
- After clicking, capture a small crop to confirm the dialog closed, then update `lastCheckAt`.

### 4. Input discipline

While the app is generating, only interact to approve/deny a permission dialog, stop a stuck task, or send the nudge. Never spam clicks or Enter.

### 5. Scheduling the 30-minute checks

- If the session has a scheduling tool (`schedule_create` / `schedule_edit`), register a temporary task targeting **this session**, repeating every 30 minutes. Put the external task id and `workingDir` in the prompt so the wake-up is self-contained.
- Example prompt: `检查外部派单 <id>：先 Get-DirectoryChanges -Path <workingDir> -Since <lastCheckAt>；无新文件再看 <app> 界面，按 SKILL.md 的监控流程处理。`
- Store the schedule id in `external-dispatch.json`. Delete the schedule as soon as `status` becomes `done`, `stuck`, `limit`, or the user cancels.
- If the session has no scheduling tool, tell the user and check at the next natural turn; do not fake a 30-minute sleep inside one turn.

## Verification and logging

- Keep `<workspace>/.dsh/external-dispatch.json` current: `lastCheckAt` after every 30-minute check, `status` = `planning` / `approved` / `running` / `done` / `stuck` / `limit`.
- Use `Save-AppWindow` (PrintWindow) to capture the final result without stealing focus; `read_image` it.
- If the task asks for a file, verify the output under the task `output/` folder before reporting success.
- Append one line to `<workspace>/.dsh/dispatch-log.md`:
  `YYYY-MM-DD HH:mm | app | model | task summary | result (ok/fail/limit) | note`
- Report to the user: app, model, result summary, and any quota observation.

## References

- `references/app-profiles.md` — window titles, process names, relative coordinates, observed model lists, quirks.
- `scripts/ui_helper.ps1` — window discovery, focus, screenshot, relative click, paste, keys, integrity check, directory-change scan.
