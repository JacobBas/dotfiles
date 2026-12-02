import { expect, mock, test } from 'claude-code/testing'

const PANE = {
  plugin: 'chat-board',
  component: 'Pane',
  requestId: 'chat-board',
  props: {
    title: 'Chat board',
    isFocused: false,
    bodyColumns: 60,
    placement: 'dock',
    scroll: { offset: 0, bodyRows: 40 },
    view: {},
  },
} as const

// Two other chats that already wrote their records to the shared store.
const SEEDED = {
  'chat:a': {
    id: 'a',
    title: 'Pricing impact pipeline handoff',
    project: 'uw-workflow-service',
    branch: 'claude/pricing-impact-handoff',
    status: 'waiting',
    pr: null,
    lastAt: '2026-11-02T22:24:08.000Z',
  },
  'chat:b': {
    id: 'b',
    title: 'DD dashboard import issue',
    project: 'example-service',
    branch: 'claude/dd-dashboard-import-fix',
    status: 'review',
    pr: { number: 2609, state: 'OPEN', url: 'https://example.invalid/pr/2609' },
    lastAt: '2026-11-02T22:27:27.000Z',
  },
  'prio:b': 'now',
}

test('the board shows every chat by priority and project, and a move lands', async ($, on) => {
  mock.store(on, SEEDED)
  mock.clock(on)
  // Stand-ins for the engine beneath the plugin.
  on('command.register', () => ({ value: { command: 'board' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('process.run', () => ({
    value: { exitCode: 1, stdout: '', stderr: '', isStdoutTruncated: false, isStderrTruncated: false },
  }))
  on('session.id', () => ({ value: 'self' }))
  on('session.root', () => ({ value: '/repo' }))
  on('session.cwd', () => ({ value: '/repo' }))
  on('session.repo', () => ({ value: null }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))

  await $.session.start({ cwd: '/repo', surface: 'desktop', isInteractive: true })

  const ui = await $.ui.mount({ ...PANE, surface: 'desktop' })
  expect(await ui.find({ type: 'Text', text: /🔥 Now \(1\)/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /PR to review/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /needs your input/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /uw-workflow-service/ })).toBeDefined()

  // Move the waiting chat to Now: both chats then sit under Now.
  await ui.press({ key: 'a:now' })
  expect(await ui.find({ type: 'Text', text: /🔥 Now \(2\)/ })).toBeDefined()
  await ui.unmount()
})
