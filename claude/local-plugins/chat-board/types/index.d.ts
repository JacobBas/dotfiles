// What each chat writes about itself to the shared $.store, under `chat:<id>`.
// Only the chat itself writes this key, so concurrent chats never clobber
// each other's record.
export type ChatStatus = 'running' | 'waiting' | 'review' | 'idle'

export type ChatRecord = {
  id: string
  title: string
  project: string
  branch: string | null
  status: ChatStatus
  pr: { number: number; state: string; url: string } | null
  lastAt: string
}

// Priority lives under its own key, `prio:<id>`, written only by the board's
// buttons, so a chat rewriting its own record can never undo a move.
export type Priority = 'now' | 'next' | 'later' | 'done'

// One card on the board: a chat's record joined with its priority.
export type ChatCard = ChatRecord & { priority: Priority }

declare module 'claude-code' {
  interface PluginState {
    'chat-board': { cards: Shaped<ChatCard[]>; selfId: string }
  }
}
