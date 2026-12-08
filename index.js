import { readFileSync } from 'node:fs'
import { join, sep } from 'node:path'
import { fileURLToPath } from 'node:url'
import z from '@deepseek-ai/schemastery'

const skillDir = fileURLToPath(new URL('./skills/external-agent-dispatch/', import.meta.url))
const skillFile = join(skillDir, 'SKILL.md')

const TIER_LABELS = {
  free: '免费档（Trae Kuka-T / WorkBuddy Hy4 flash）',
  ds: 'DeepSeek-V4.1-Flash（性价比档）',
  m4: 'MiniMax-M4（重任务档）',
}

export const Config = z.object({
  enabled: z.boolean().default(true).volatile().description('外包总开关：开启后，实质性任务自动外派给已启用的 agent'),
  agents: z.object({
    trae: z.boolean().default(true).volatile().description('允许外派到 Trae'),
    workbuddy: z.boolean().default(true).volatile().description('允许外派到 WorkBuddy'),
    doubao: z.boolean().default(true).volatile().description('允许外派到豆包'),
  }),
  tiers: z.object({
    free: z.boolean().default(true).volatile().description('允许使用免费档：Trae Kuka-T / WorkBuddy Hy4 flash'),
    ds: z.boolean().default(true).volatile().description('允许使用 DeepSeek-V4.1-Flash'),
    m4: z.boolean().default(true).volatile().description('允许使用 MiniMax-M4'),
  }),
})

function parseSkill(raw) {
  const match = /^---\r?\n([\s\S]*?)\r?\n---(?:\r?\n|$)/u.exec(raw)
  if (!match) throw new Error('external-agent-dispatch: SKILL.md has no YAML frontmatter')
  const description = /^description:\s*(.+)$/mu.exec(match[1])?.[1]?.trim()
  if (!description) throw new Error('external-agent-dispatch: SKILL.md has no description')
  return { description, content: raw.slice(match[0].length).trim() }
}

function readValue(ref, fallback) {
  if (ref !== undefined && ref !== null && typeof ref.get === 'function') {
    const value = ref.get()
    return value === undefined ? fallback : value
  }
  return ref === undefined ? fallback : ref
}

function current(config) {
  const agents = config?.agents ?? {}
  const tiers = config?.tiers ?? {}
  const allowedAgents = []
  if (readValue(agents.trae, true) !== false) allowedAgents.push('Trae')
  if (readValue(agents.workbuddy, true) !== false) allowedAgents.push('WorkBuddy')
  if (readValue(agents.doubao, true) !== false) allowedAgents.push('豆包')
  const allowedTiers = []
  if (readValue(tiers.free, true) !== false) allowedTiers.push('free')
  if (readValue(tiers.ds, true) !== false) allowedTiers.push('ds')
  if (readValue(tiers.m4, true) !== false) allowedTiers.push('m4')
  return {
    enabled: readValue(config?.enabled, true) !== false && allowedAgents.length > 0 && allowedTiers.length > 0,
    agents: allowedAgents,
    tiers: allowedTiers,
  }
}

function tierText(tiers) {
  return tiers.map((tier) => TIER_LABELS[tier]).join('；')
}

function instruction(config) {
  const state = current(config)
  if (!state.enabled) {
    return '外包总开关已关闭，或者三个 agent / 三个模型档位都被关闭：所有任务留在 DSH，不要调用任何外部 agent。'
  }
  const only = `只允许外派到：${state.agents.join('、')}；未列出的平台不得调用。`
  const tiers = `可用模型档位：${tierText(state.tiers)}。未勾选的档位不得使用。`
  if (state.tiers.length === 1 && state.tiers[0] === 'free') {
    return `插件总开关开启。${only} ${tiers} 固定使用免费档，不要升级到 DeepSeek-V4.1-Flash 或 MiniMax-M4；免费档不可用或到日限额时告知用户并停下。`
  }
  if (state.tiers.length === 1 && state.tiers[0] === 'ds') {
    return `插件总开关开启。${only} ${tiers} 固定使用 DeepSeek-V4.1-Flash；不要使用免费档或 MiniMax-M4；都不可用时告知用户。`
  }
  if (state.tiers.length === 1 && state.tiers[0] === 'm4') {
    return `插件总开关开启。${only} ${tiers} 固定使用 MiniMax-M4；不要降级到免费档或 DeepSeek-V4.1-Flash；M4 不可用时告知用户并询问是否回退。`
  }
  return `插件总开关开启。${only} ${tiers} 在已勾选档位内按任务难度自动选择：简单任务优先免费档，中等任务优先 DeepSeek-V4.1-Flash，困难任务优先 MiniMax-M4。某个档位未勾选时退到已勾选的相邻档位；所有已勾选档位都不可用时告知用户。`
}

export const name = 'external-agent-dispatch'
export const inject = ['skills', 'systemPrompt']

export function apply(ctx, config) {
  const readConfig = () => config

  ctx.effect(() => ctx.skills.registerProvider(control => ({
    name: 'dsh-agent-dispatch',
    async list() {
      const raw = readFileSync(skillFile, 'utf8')
      const { description } = parseSkill(raw)
      return {
        candidates: [{
          name: 'external-agent-dispatch',
          description,
          invocation: { modelInvocable: true, userInvocable: true },
          provider: 'dsh-agent-dispatch',
          source: 'custom',
          rank: 300,
          resourceBase: { kind: 'directory', path: skillDir.split(sep).join('/') },
          locator: skillFile,
        }],
        complete: true,
      }
    },
    async get(candidate) {
      const raw = readFileSync(skillFile, 'utf8')
      const { content } = parseSkill(raw)
      const { rank, locator, ...summary } = candidate
      return { ...summary, content: `${content}\n\n## Active user model policy\n\n${instruction(readConfig())}` }
    },
  })))

  ctx.effect(() => ctx.systemPrompt.variable('dsh_agent_dispatch_policy', () => instruction(readConfig())))
  ctx.effect(() => ctx.systemPrompt.section({
    name: 'external-agent-dispatch:routing',
    order: 500,
    text: 'The dsh-agent-dispatch plugin is installed. For every substantive user task, automatically dispatch to an external agent first — do not wait for the user to say "dispatch", "delegate", or name an app. Before dispatching, decide whether the task should be split into independent subtasks; dispatch the external-suitable subtasks and keep DSH-native work in DSH. Do not spawn a DSH subagent just to operate the GUI. Follow the external-agent-dispatch skill and the configured model policy. Only trivial conversation and DSH self-configuration/plugin-management tasks stay in DSH. {{dsh_agent_dispatch_policy}}',
  }))
}