export type Pending = { command: string; copied: boolean | null }

declare module 'claude-code' {
  interface PluginState {
    'bang-copy': {
      pending: Pending | null
    }
  }
}
