# App profiles — external-agent-dispatch

Observed on this machine (2026-12-08, Windows, screen 1920×1080, scaling 1:1). Coordinates are **relative to each app window's top-left** at its default size. Recheck with a screenshot when the window size or app version changes.

## Resolution-independent percentages first

Use `Click-AppPercent -Window $w -XPercent … -YPercent …` for every click. The pixel coordinates below are only the calibration baseline. Percentages are `x / windowWidth * 100` and `y / windowHeight * 100`.

| App | Control | X% | Y% |
|---|---|---:|---:|
| WorkBuddy | 新建任务 | 5.40 | 15.82 |
| WorkBuddy | Composer (new-task page) | 45.34 | 37.50 |
| WorkBuddy | Model chip (new-task page) | 78.64 | 48.14 |
| WorkBuddy | Send (new-task page) | 89.51 | 48.14 |
| WorkBuddy | Context ring (task page) | 75.41 | 90.82 |
| Trae | 新建任务 | 6.39 | 8.00 |
| Trae | Composer | 59.03 | 47.78 |
| Trae | Model button | 75.69 | 51.44 |
| Trae | Send | 86.81 | 51.44 |
| Trae | Dropdown scroll point | 69.44 | 83.33 |
| Doubao | 新工作任务 | 5.14 | 14.97 |
| Doubao | Composer | 58.74 | 84.75 |
| Doubao | Model button | 82.23 | 93.64 |
| Doubao | Dropdown scroll point | 88.11 | 77.68 |

If the current window aspect ratio differs greatly from the baseline (e.g. a very short window), screenshot first and recheck the percentage. For a new layout, measure once and append a row for that window size.

## WorkBuddy

- Process: `WorkBuddy-app` (launcher `WorkBuddy.exe` in `C:\Program Files\WorkBuddy`)
- Window title: `WorkBuddy`; class `Chrome_WidgetWin_1`
- Observed rect: `X=412, Y=173, W=1297, H=752`
- Version: 5.12.3

| Control | Relative X | Relative Y | Notes |
|---|---:|---:|---|
| 新建任务 | 70 | 119 | Top sidebar item. **Do not** click y≈149 — that is 助理. |
| 助理 (avoid) | 70 | 149 | Wrong page for task dispatch. |
| Composer | 588 | 282 | Big input on the new-task page. |
| Model chip | 1020 | 362 | Shows `Hy4 flash` / `DeepSeek-V4.1-Flash`. |
| Send | 1161 | 362 | Paper-plane button at the right of the composer. |

Model notes:
- Free: `Hy4 flash` (shown in the chip; consumption `0`).
- Paid standard: `DeepSeek-V4.1-Flash` comes from `~/.workbuddy/models.json` (`id: deepseek-flash`); also `mimo-v2.6-pro` and `mimo-v2.6-flash`. Do not display or copy the API keys in that file.
- Paid heavy: `MiniMax-M4` appears in the model dropdown at `0.35x` credits. WorkBuddy may show a smaller default context (300K); before execution open the context ring and set the rightmost `1M 上下文·超长` (1000.0K). Use it only for hard, long-horizon tasks.
- `新建任务` opens the `WorkBuddy, 我帮你` page with quick-action chips; the composer is directly below.

Quirks:
- When DSH runs a PowerShell command, the DSH window can return to the foreground. Always call `Show-AppWindow` immediately before a click.
- If the user is typing in DSH, stop all input.

### Context window (Hy4 flash = 960K; MiniMax-M4 = 1M)

Single method: use the **bottom context ring** after the task's first message.

- The ring is the small circle immediately left of the model chip on the composer's bottom row. Its X position shifts with the model-name length:
  - `Hy4 flash` chip → ring at relative `(978, 683)`.
  - `Xiaomi MiMo-V2.6-Pro` chip → ring at relative `(895, 683)`.
- Clicking the ring opens the `上下文用量` panel. Observed for Hy4 flash: `31.2K / 960.0K`, bottom label `960K 上下文·超长`, and a three-dot slider whose knob was on the **rightmost** dot.
- Set the **rightmost** tier: Hy4 flash = `960K 上下文·超长`; MiniMax-M4 = `1M 上下文·超长` / `1000.0K`. MiniMax-M4 defaults to 300K, so this step is required for M4.
- The ring is absent on a brand-new task before its first message. Do this right after the plan reply, before approving execution.
- Close the panel by clicking outside it.

## Trae CN

- Process: `Trae CN`; window title `TRAE CN - Agent` (or the current project name); class `Chrome_WidgetWin_1`
- Observed rect: `X=266, Y=55, W=1440, H=900`
- Version: 3.4.28 (new centered "Build With TRAE" layout)

| Control | Relative X | Relative Y | Notes |
|---|---:|---:|---|
| 新建任务 | 92 | 72 | Top-left of the sidebar. |
| Composer | 850 | 430 | Centered input with `@ 添加上下文，/ 使用命令和技能`. |
| Model button | 1090 | 463 | Bottom-right of the composer; currently showed `Kuka-T Max`. |
| Send | 1250 | 463 | Up-arrow button; `Enter` also sends. |

Model dropdown observed (opens downward-right from the model button; **scroll inside it** — the list is longer than the visible box):

| Row | Price label | Approx location |
|---|---|---:|
| Kuka-T | 0.00x (限时免费) | top |
| Seed-2.1-Turbo / Pro / Evolving / Seed-Code | 0.20x / 0.80x / 0.80x / 0.06x | upper group |
| GLM-5.4 / GLM-5.3-Flash / GLM-5.3-FlashX / GLM-5.3 | — / 0.08x / 0.31x / 0.78x | middle |
| **MiniMax-M4** | **0.37x** | bottom, just above `添加模型` |
| DeepSeek-V4.1-Flash | 0.12x (限时折扣) | lower group |
| MiniMax-M3.1-Flash / MiniMax-M3 | 0.09x / 0.26x | lower group |

Notes:
- `Kuka-T` is a limited-time free model with a daily quota; the model button must read `Kuka-T` after selection.
- `MiniMax-M4` is at the **bottom of the list**, above `添加模型`; scroll down to reach it.
- The `自动审批` toggle at the bottom applies to tool/command approvals; leave it unchanged.

## Doubao

- Process: `Doubao`; window title `豆包`; class `Chrome_WidgetWin_1`
- Observed rect: `X=304, Y=184, W=1362, H=708`
- Version: Doubao Work desktop UI with `对话` / `工作` tabs

| Control | Relative X | Relative Y | Notes |
|---|---:|---:|---|
| 新工作任务 | 70 | 106 | Left sidebar, top item. |
| Composer | 800 | 600 | Bottom input `发消息或创建任务...`. |
| Model button | 1120 | 663 | Bottom-right text such as `DeepSeek V4.1 Flash 最高`. |
| Send | — | — | Press `Enter` in the composer; the visible right icon is the microphone. |

Model dropdown observed (opens upward-right from the model button; **scroll inside it**):

| Row | Price label |
|---|---:|
| 自动 / 豆包 2.1 Lite / 豆包 2.1 Pro | 小额免费 / 0.01x / 0.65x |
| DeepSeek V4.1 Flash | 0.01x (限时优惠) |
| GLM 5.4 / Qwen 4 Max / Kimi K3.1 Pro / Kimi K3 | 0.80x / 0.47x / 0.95x / 1.48x |
| MiniMax M4 | 0.38x |
| Step 5 / MiMo V2.6 Pro / MiMo V2.6 Flash | 0.38x / 0.07x / 0.03x |

Notes:
- `MiniMax M4` is in the middle-lower part of the list; **scroll down** to reach it.
- `DeepSeek V4.1 Flash` is at the top with a limited-time `0.01x` discount.
- The `工作` tab must be active for model selection; the `对话` tab is the plain chat UI.

## Working directories

- **Trae:** the open project folder is the working directory. Before dispatch, open/create the task folder as a project, or include the absolute task path in the prompt.
- **WorkBuddy:** no obvious working-directory picker in the composer; put `工作目录：<absolute path>` in the prompt and require outputs under `<task>/output/`.
- **Doubao:** unknown; include the absolute path in the prompt and verify outputs on disk.

## Run-state controls and permission dialogs

- **Stop/interrupt:** while a task is generating, the send button becomes a stop/square button at the same position — WorkBuddy `(1161, 362)`, Trae `(1172, 841)`. Click it once, wait for the input box to become editable, then send the nudge.
- **Progress text:** WorkBuddy shows `已处理 Xs` and status lines such as `深度思考中`; Trae shows a progress area above the composer. Compare consecutive screenshots rather than trusting one.
- **Permission dialogs:** not yet captured on this machine. On first encounter, screenshot, read the dialog text and the exact buttons, record their relative coordinates here, and follow the approve/deny rules in `SKILL.md`. Never approve a destructive action just to keep the task moving.
- **Do not toggle `自动审批`** in Trae or change WorkBuddy's `默认权限` unless the user explicitly asks; those are user security settings.

## General measurement method

1. `Show-AppWindow -Process '<process>'`
2. `Save-Screen` or `Save-AppWindow`, then `read_image`.
3. If controls are small, crop the region at 1:1 with System.Drawing and read the crop.
4. Record the center of the clickable control as `(screenX - windowX, screenY - windowY)`.
5. Keep a screenshot after each click; never assume a click landed.
