# Changelog

## 1.4.0 - 2026-12-08

- Resolution-adaptive coordinates: click/move/scroll use window-relative percentages instead of fixed pixels, so 1080p / 2K / 4K and different DPI scalings work.
- Store baseline percentages in `app-profiles.md`; recalibrate only when an app layout changes.

## 1.3.0 - 2026-12-08

- Replace the model-policy dropdown with three multi-select tier switches (free / DeepSeek-V4.1-Flash / MiniMax-M4); auto-select difficulty within the enabled set.
- Add task-decomposition and subagent-outsourcing judgment: split multi-part tasks, dispatch external-suitable subtasks serially, keep DSH-native work and use DSH subagents only for analysis/verification.
- Remove the hover flyout (click to expand agent switches).

## 1.2.4 - 2026-12-08

- Move the composer control to the `conversation.input.right` slot, immediately left of the model selector.
- Use the Host entry id `external-agent-dispatch` for the config form.

## 1.2.3 - 2026-12-08

- Use the Host entry id `external-agent-dispatch` for the config form, so the master switch and model dropdown actually write.
- Replace the hover flyout with a click-to-expand agent switch list.

## 1.2.2 - 2026-12-08

- Make config fields volatile so the composer master switch, agent switches, and model dropdown actually persist.
- Move the composer pill slightly to the right.
- Add a safe fallback when the bundle config page has no form.

## 1.2.1 - 2026-12-08

- Move the composer control to the composer tool row, left of the model selector, instead of the dock below the composer.
- Keep the bundle configuration page in Plugins.

## 1.2.0 - 2026-12-08

- Add a composer control: master outsource switch, hover flyout with independent Trae / WorkBuddy / Doubao switches, and the model-policy dropdown.
- Add the same controls to the bundle configuration page in Plugins.
- Host policy now respects the master switch and per-agent switches; turning the master off unregisters the automatic dispatch prompt.

## 1.1.0 - 2026-12-08

- Add the `modelPolicy` plugin setting: auto / free / DeepSeek-V4.1-Flash / MiniMax-M4.
- Default is `auto`: choose free tier, DeepSeek-V4.1-Flash, or MiniMax-M4 by task difficulty.
- Automatic dispatch: while the plugin is enabled, substantive tasks are routed without a user prompt.
- Mention MiniMax-M4 in the package description and Plugin Manager metadata.
- Add `@deepseek-ai/schemastery` dependency for the config schema.

## 1.0.3 - 2026-12-08

- Fix mojibake in README and PUBLISHING.md (UTF-8 text was double-encoded).

## 1.0.2 - 2026-12-08

- Correct the LICENSE copyright holder name.

## 1.0.1 - 2026-12-08

- Fix package.json UTF-8 BOM that DSH's installation validator rejected.
- Clarify install name: dsh-agent-dispatch.

## 1.0.0 - 2026-12-08

- Initial release.
- Global `external-agent-dispatch` skill registered by a Host-only bundle.
- Routing across Trae, WorkBuddy, and Doubao for Kuka-T, Hy4 flash, DeepSeek-V4.1-Flash, and MiniMax-M4.
- Two-phase plan -> review -> execution workflow.
- WorkBuddy context checks (Hy4 flash 960K, MiniMax-M4 1M).
- 30-minute working-directory monitoring, permission handling, stall recovery.
- Windows UI automation helper with window discovery, focus, screenshots, relative clicks, and directory-change checks.