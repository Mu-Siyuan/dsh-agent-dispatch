window.__ModuleLoader__.load({
  id: 'dsh-agent-dispatch',
  factory(require) {
    const React = require('react')
    const h = React.createElement

    const TIERS = [
      { key: 'free', label: '免费档（Kuka-T / Hy4 flash）' },
      { key: 'ds', label: 'DeepSeek-V4.1-Flash' },
      { key: 'm4', label: 'MiniMax-M4' },
    ]

    function useForm(form) {
      const [snap, setSnap] = React.useState(form.getSnapshot())
      React.useEffect(() => form.subscribe(() => setSnap(form.getSnapshot())), [form])
      return snap
    }

    function Toggle({ checked, onChange, label }) {
      return h('label', {
        style: { display: 'flex', alignItems: 'center', gap: 6, fontSize: 12, cursor: 'pointer', userSelect: 'none' },
      },
        h('input', { type: 'checkbox', checked, onChange: (e) => onChange(e.target.checked) }),
        h('span', null, label))
    }

    function Control({ form, page }) {
      if (!form) {
        return page
          ? h('div', { style: { fontSize: 12, opacity: 0.65 } }, '配置表单不可用；请使用输入框左侧的「外包」按钮。')
          : null
      }
      return h(Inner, { form, page })
    }

    function Inner({ form, page }) {
      const snap = useForm(form)
      const [open, setOpen] = React.useState(Boolean(page))
      const [agentsOpen, setAgentsOpen] = React.useState(false)
      if (!snap) return null
      if (snap.status === 'loading') return page ? h('div', { style: { fontSize: 12, opacity: 0.6 } }, '配置加载中…') : null
      const value = snap.value || {}
      const enabled = value.enabled !== false
      const agents = value.agents || {}
      const tiers = value.tiers || {}
      const agentCount = ['trae', 'workbuddy', 'doubao'].filter((k) => agents[k] !== false).length
      const enabledTiers = TIERS.filter((t) => tiers[t.key] !== false)
      const tierCount = enabledTiers.length
      const active = enabled && agentCount > 0 && tierCount > 0
      const tierSummary = tierCount === 0 ? '无档位' : tierCount === 3 ? 'auto' : enabledTiers.map((t) => t.label.split('（')[0]).join('+')
      const write = (path, v) => form.mutate([{ op: 'set', path, value: v }], snap.revision)

      const rowStyle = { display: 'flex', alignItems: 'center', gap: 8, fontSize: 12 }
      const panelStyle = {
        border: '1px solid var(--dsw-alias-border-l2, rgba(127,127,127,0.35))',
        borderRadius: 10,
        background: 'var(--dsw-alias-bg-layer-2, rgba(127,127,127,0.10))',
        color: 'var(--dsw-alias-label-primary, inherit)',
        padding: '10px 12px',
        marginTop: 6,
        display: 'flex',
        flexDirection: 'column',
        gap: 8,
        minWidth: 280,
      }
      const pillStyle = {
        appearance: 'none',
        font: 'inherit',
        fontSize: 12,
        lineHeight: 1.4,
        cursor: 'pointer',
        border: '1px solid var(--dsw-alias-border-l2, rgba(127,127,127,0.35))',
        borderRadius: 999,
        padding: '3px 10px',
        background: active ? 'var(--dsw-alias-bg-layer-2, rgba(127,127,127,0.12))' : 'transparent',
        color: 'var(--dsw-alias-label-secondary, inherit)',
      }

      const agentMenu = h('div', {
        style: {
          marginTop: 4,
          border: '1px solid var(--dsw-alias-border-l2, rgba(127,127,127,0.35))',
          borderRadius: 10,
          background: 'var(--dsw-alias-bg-layer-1, rgba(40,40,40,0.96))',
          color: 'var(--dsw-alias-label-primary, inherit)',
          padding: '10px 12px',
          display: 'flex',
          flexDirection: 'column',
          gap: 8,
          minWidth: 180,
        },
      },
        h('div', { style: { fontSize: 11, opacity: 0.6 } }, '外派到（独立开关）'),
        h(Toggle, { checked: agents.trae !== false, onChange: (v) => write(['agents', 'trae'], v), label: 'Trae' }),
        h(Toggle, { checked: agents.workbuddy !== false, onChange: (v) => write(['agents', 'workbuddy'], v), label: 'WorkBuddy' }),
        h(Toggle, { checked: agents.doubao !== false, onChange: (v) => write(['agents', 'doubao'], v), label: '豆包' }))

      const panel = h('div', { style: panelStyle },
        h('div', { style: { ...rowStyle, justifyContent: 'space-between' } },
          h(Toggle, { checked: enabled, onChange: (v) => write(['enabled'], v), label: '开启外包' }),
          h('span', { style: { fontSize: 11, opacity: 0.6 } }, `已启用 ${agentCount}/3 个 agent`)),
        h('div', { style: { ...rowStyle, justifyContent: 'space-between' } },
          h('span', { style: { opacity: 0.8 } }, '外派到'),
          h('button', {
            type: 'button',
            style: { ...pillStyle, padding: '2px 9px' },
            onClick: () => setAgentsOpen((v) => !v),
          }, `${agentCount}/3 ${agentsOpen ? '▾' : '▸'}`)),
        agentsOpen ? agentMenu : null,
        h('div', { style: { fontSize: 11, opacity: 0.6 } }, '外包模型（可多选，按任务难度在勾选档位内自动选）'),
        TIERS.map((t) => h(Toggle, {
          key: t.key,
          checked: tiers[t.key] !== false,
          onChange: (v) => write(['tiers', t.key], v),
          label: t.label,
        })))

      if (page) {
        return h('div', { style: { display: 'flex', flexDirection: 'column', gap: 4 } },
          h('div', { style: { fontSize: 13, fontWeight: 600 } }, '外部 agent 外包'),
          h('div', { style: { fontSize: 12, opacity: 0.65 } }, '总开关、外派到哪些 agent、以及允许使用的模型档位。'),
          panel)
      }

      return h('div', { style: { position: 'relative', display: 'flex', alignItems: 'center', marginLeft: 0, marginRight: 6 } },
        h('button', { type: 'button', style: pillStyle, onClick: () => setOpen((v) => !v) },
          `${active ? '●' : '○'} 外包 ${active ? '开' : '关'} · ${tierSummary} · ${agentCount}/3 ▾`),
        open ? h('div', {
          style: {
            ...panelStyle,
            position: 'absolute',
            bottom: '100%',
            right: 0,
            marginBottom: 6,
            zIndex: 100,
          },
        }, panel.props.children) : null)
    }

    function apply(ctx) {
      ctx.inject(['configForms'], (sctx) => {
        const form = sctx.configForms.get('external-agent-dispatch')
        if (!form) return
        sctx.effect(() => sctx.slots.inject('conversation.input.right', () => sctx.slots.register({
          name: 'conversation.input.right',
          id: 'dsh-agent-dispatch',
          order: 12,
        }, () => h(Control, { form }))), 'dsh-agent-dispatch: composer control')
        sctx.effect(() => sctx.slots.inject('plugins.bundle.config', () => sctx.slots.register({
          name: 'plugins.bundle.config',
          key: 'dsh-agent-dispatch',
        }, (props) => h(Control, { form: props.form, page: props.view !== 'summary' }))), 'dsh-agent-dispatch: bundle config')
      })
    }

    return { inject: ['slots'], apply }
  },
})