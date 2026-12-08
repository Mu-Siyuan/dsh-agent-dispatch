# dsh-agent-dispatch

A DeepSeek Harness (DSH) plugin that turns DSH into a supervisor for other agent apps on the same Windows machine. It routes substantive tasks to **Trae**, **WorkBuddy**, or **Doubao**, drives their GUIs with keyboard/mouse, and checks the result — while DSH keeps the judgment and approval.

## What it does

- **Composer control**: a pill below the input, on the right near the model bar. Click it for the master `开启外包` switch; hover `外派到` for the three independent agent switches (Trae / WorkBuddy / 豆包); the same panel has the `外包模型` dropdown.
- **Automatic dispatch**: while the plugin is enabled and the master switch is on, every substantive task is routed to an external agent without needing a phrase like “dispatch to WorkBuddy”. Only trivial chat and DSH self-configuration stay in DSH.
- **Model tier switches** (Plugin settings / composer panel, multi-select):
  - `免费档（Kuka-T / Hy4 flash）`
  - `DeepSeek-V4.1-Flash`
  - `MiniMax-M4`
  - All three are enabled by default: the model auto-selects by task difficulty within the enabled set. If only one is enabled it is fixed; if none is enabled, dispatch stays off.
- **Model routing**
  - Free tier: Trae `Kuka-T`, WorkBuddy `Hy4 flash`.
  - Standard paid tier: `DeepSeek-V4.1-Flash` on Trae / WorkBuddy / Doubao.
  - Heavy tier: `MiniMax-M4` on all three for hard, long-horizon tasks (scroll down in the model list).
- **Two-phase dispatch**: every external task first returns a plan; DSH reviews it, then sends the execution message. The external agent never executes on the first message.
- **Task decomposition**: multi-part tasks are split into independent subtasks; external-suitable ones are outsourced serially with a queue file, DSH-native work stays in DSH. DSH subagents are for analysis/verification, not for clicking the GUI.
- **Context checks**: WorkBuddy `Hy4 flash` → `960K 上下文·超长`; `MiniMax-M4` → `1M 上下文·超长` (default is 300K in WorkBuddy).
- **Monitoring**: 30-minute working-directory checks, permission dialog judgment, stall detection, stop-and-nudge recovery, and final output verification.
- **Verification before sending**: model label, prompt text, and context tier are checked from a screenshot before each send.

## Install

### Option A — by package name (recommended)

Once published to npm, in DSH:

**Plugins → Add plugin → enter `dsh-agent-dispatch`**

### Option B — by GitHub repository URL

Push this folder to GitHub, then use the repository URL in the same dialog:

```
https://github.com/Mu-Siyuan/dsh-agent-dispatch
```

### Option C — local directory

**Plugins → Add plugin → enter the absolute path to this folder.**

The bundle is enabled by default. After installation, the `external-agent-dispatch` skill appears in every session. You can also invoke it directly with `/external-agent-dispatch`.

## Requirements

- DeepSeek Harness Desktop on Windows.
- Trae CN, WorkBuddy, and/or Doubao installed and logged in.
- DSH full-access mode (or at least a non-Low integrity shell) for keyboard/mouse automation. Low-integrity shells cannot send input to normal windows.
- The target apps must be running (or startable) and visible on the interactive desktop.

## Usage examples

- `把这份 PPT 派给 WorkBuddy，用 Hy4 flash 做。`
- `这个重构任务交给 Trae 的 Kuka-T，先出方案，我审核后再执行。`
- `用 MiniMax-M4 处理这个复杂工程任务，三个平台哪个便宜用哪个。`
- `/external-agent-dispatch`

## Notes and limitations

- This plugin drives **GUI** surfaces; the vendors do not expose task APIs. Controls are located with **window-relative percentages** (not fixed pixels), so 1080p, 2K, 4K and different DPI scalings work as long as the app layout stays proportional. Re-measure `references/app-profiles.md` only after an app layout change.
- The plugin does not store or require API keys. WorkBuddy's own `models.json` may contain keys — never share it.
- UI automation is inherently brittle. If a target app changes its layout, update `app-profiles.md` or re-run the calibration steps in the skill.
- Not affiliated with Trae, WorkBuddy, Doubao, MiniMax, or DeepSeek.

## Structure

```
package.json
cordis.patch.yml
index.js                  # registers the skill + routing prompt
locale/en.json, zh.json   # Plugin Manager metadata
icon.svg
skills/external-agent-dispatch/
  SKILL.md
  references/app-profiles.md
  scripts/ui_helper.ps1
```

## License

MIT
