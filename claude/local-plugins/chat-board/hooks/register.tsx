import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { ChatCard, ChatRecord, ChatStatus, Priority } from '../types'

// POC of a cross-chat board. A mod only sees the chat it runs in, so every
// chat with this mod installed writes a record about itself to the mod's
// $.store (one JSON file shared by all sessions), and the board pane in any
// chat reads every record back on a timer.

const PANE = 'chat-board'
const REFRESH_MS = 4000
const PRIORITIES: Priority[] = ['now', 'next', 'later', 'done']
const PRIORITY_LABEL: Record<Priority, string> = {
  now: '🔥 Now',
  next: 'Next',
  later: 'Later',
  done: 'Done',
}
const STATUS_BADGE: Record<ChatStatus, string> = {
  waiting: '⚠ needs your input',
  review: '👀 PR to review',
  running: '⏳ running',
  idle: '· idle',
}
// Within a priority, chats that need you sort first.
const STATUS_ORDER: Record<ChatStatus, number> = { waiting: 0, review: 1, running: 2, idle: 3 }

// Bump the shape tag whenever ChatCard's fields change so a reload discards
// cards an earlier version stored instead of drawing them with missing fields.
const cards = atom({ plugin: 'chat-board', key: 'cards' } as const, [], { shape: 'cards-1' })
const selfId = atom({ plugin: 'chat-board', key: 'selfId' } as const, '')

const recordKey = (id: string) => `chat:${id}`
const prioKey = (id: string) => `prio:${id}`
const basename = (path: string) => path.replace(/\/+$/, '').split('/').pop() ?? path

// Reads this chat's record from the store, applies `change`, and writes it
// back. Only this chat ever writes its own `chat:<id>` key.
async function patchSelf($: EngineInterface, change: Partial<ChatRecord>) {
  const id = await $.session.id()
  const old = ((await $.store.get(recordKey(id))) ?? {}) as Partial<ChatRecord>
  const next: ChatRecord = {
    id,
    title: old.title ?? 'Untitled chat',
    project: old.project ?? basename(await $.session.root()),
    branch: old.branch ?? null,
    status: old.status ?? 'idle',
    pr: old.pr ?? null,
    ...change,
    lastAt: new Date().toISOString(),
  }
  await $.store.set(recordKey(id), next)
}

// Rebuilds the board from every chat's record plus its priority, and
// writes it to the `cards` atom, which redraws the pane.
async function refresh($: EngineInterface) {
  const keys: string[] = await $.store.keys()
  const list: ChatCard[] = []
  for (const key of keys) {
    if (!key.startsWith('chat:')) continue
    const record = (await $.store.get(key)) as ChatRecord | undefined
    if (!record?.id) continue
    const priority = ((await $.store.get(prioKey(record.id))) as Priority | undefined) ?? 'next'
    list.push({ ...record, priority })
  }
  await update($, cards, () => list)
}

// The project is the repository's name (the main tree's, so worktrees of one
// repo group together), falling back to the session's folder name.
async function project($: EngineInterface): Promise<string> {
  const repo = await $.session.repo()
  return basename(repo?.root ?? (await $.session.root()))
}

async function branch($: EngineInterface): Promise<string | null> {
  const ran = await $.process.run(['git', 'rev-parse', '--abbrev-ref', 'HEAD'], {
    cwd: await $.session.cwd(),
    timeoutMs: 3000,
  })
  return ran.exitCode === 0 ? ran.stdout.trim() : null
}

// Asks gh for the PR of the current branch; null when there is none or gh
// is missing or unauthenticated.
async function pullRequest($: EngineInterface): Promise<ChatRecord['pr']> {
  const ran = await $.process.run(['gh', 'pr', 'view', '--json', 'number,state,url'], {
    cwd: await $.session.cwd(),
    timeoutMs: 8000,
  })
  if (ran.exitCode !== 0) return null
  try {
    return JSON.parse(ran.stdout)
  } catch {
    return null
  }
}

// Heuristic for "needs your input": the turn's final answer asks something.
// Looks only at the tail, where a closing question sits.
const asksSomething = (answer: string) => /\?\s*\**\s*$/m.test(answer.trim().slice(-400))

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'board',
      description: 'Show every chat on a priority × project board',
    })
    const id = await $.session.id()
    await update($, selfId, () => id)
    await patchSelf($, { project: await project($), branch: await branch($) })
    await refresh($)
    // Keep the board current with what other chats write.
    $.clock.every(REFRESH_MS, () => void refresh($))

    return next(e)
  })

  on('command.run', { command: 'board' }, async $ => {
    await refresh($)
    await $.ui.open({ id: PANE, title: 'Chat board' })

    return { text: 'Chat board opened.' }
  })

  // A prompt from the person: this chat is now running. The first prompt
  // doubles as the chat's title, since a mod cannot read the app's title.
  on('turn.start', async ($, e, next) => {
    if (e.agentId !== undefined) return next(e)
    // Automated turns (task notifications, session events) arrive as tagged
    // text like "<task-notification>"; they never name the chat.
    const isAutomated = e.text.trimStart().startsWith('<')
    const id = await $.session.id()
    const old = (await $.store.get(recordKey(id))) as ChatRecord | undefined
    const title =
      !isAutomated && (!old?.title || old.title === 'Untitled chat')
        ? e.text.replace(/\s+/g, ' ').trim().slice(0, 70) || 'Untitled chat'
        : old?.title ?? 'Untitled chat'
    await patchSelf($, { status: 'running', title })
    void refresh($)

    return next(e)
  })

  // The turn ended: decide what the chat needs from the person.
  on('turn.complete', async ($, e, next) => {
    const done = await next(e)
    if (e.agentId !== undefined) return done
    const pr = await pullRequest($)
    let status: ChatStatus = 'idle'
    if (!e.isAborted && asksSomething(e.answer)) status = 'waiting'
    else if (pr?.state === 'OPEN') status = 'review'
    await patchSelf($, { status, pr, branch: await branch($) })
    void refresh($)

    return done
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text, Button } = $.ui.resolve(e)
    const all = await read($, cards)
    const me = await read($, selfId)

    // Writes a chat's priority, then redraws from the store.
    const move = (id: string, priority: Priority) => async () => {
      await $.store.set(prioKey(id), priority)
      await refresh($)
    }
    // Drops a chat's card from the board (its next turn adds it back).
    const forget = (id: string) => async () => {
      await $.store.delete(recordKey(id))
      await $.store.delete(prioKey(id))
      await refresh($)
    }

    const needsYou = all.filter(c => c.status === 'waiting' || c.status === 'review').length

    return (
      <Box flexDirection="column">
        <Text dimColor>
          {all.length} chats · {needsYou} need you · refreshes every {REFRESH_MS / 1000}s
        </Text>
        {PRIORITIES.map(priority => {
          const column = all.filter(c => c.priority === priority)
          // Group the column by project, projects in name order.
          const projects = [...new Set(column.map(c => c.project))].sort()
          return (
            <Box flexDirection="column" marginTop={1}>
              <Text bold>
                {PRIORITY_LABEL[priority]} ({column.length})
              </Text>
              {column.length === 0 && <Text dimColor>  nothing here</Text>}
              {projects.map(name => (
                <Box flexDirection="column">
                  <Text color="cyan">  {name}</Text>
                  {column
                    .filter(c => c.project === name)
                    .sort((a, b) => STATUS_ORDER[a.status] - STATUS_ORDER[b.status] || b.lastAt.localeCompare(a.lastAt))
                    .map(c => (
                      <Box flexDirection="column" paddingLeft={4}>
                        <Text>
                          <Text bold={c.status === 'waiting' || c.status === 'review'}>{STATUS_BADGE[c.status]}</Text>{' '}
                          {c.title}
                          {c.id === me ? <Text dimColor> (this chat)</Text> : ''}
                        </Text>
                        <Text dimColor>
                          {c.branch ?? 'no branch'}
                          {c.pr ? ` · PR #${c.pr.number} ${c.pr.state.toLowerCase()}` : ''}
                        </Text>
                        <Box flexDirection="row">
                          {PRIORITIES.filter(p => p !== priority).map(p => (
                            <Button key={`${c.id}:${p}`} label={`→ ${PRIORITY_LABEL[p]}`} onPress={move(c.id, p)} />
                          ))}
                          <Button key={`${c.id}:forget`} label="Remove" onPress={forget(c.id)} />
                        </Box>
                      </Box>
                    ))}
                </Box>
              ))}
            </Box>
          )
        })}
      </Box>
    )
  })
}
