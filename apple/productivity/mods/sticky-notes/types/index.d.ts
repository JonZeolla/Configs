// What was typed into the open field since it was seeded; null when nothing was.
export type Draft = string | null

declare module 'claude-code' {
  interface PluginState {
    'sticky-notes': {
      // The note as the field is seeded with it.
      note: string
      draft: Draft
      isOpen: boolean
    }
  }
}
