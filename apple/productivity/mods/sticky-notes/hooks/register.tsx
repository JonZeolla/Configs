import { atom, read, update } from 'claude-code'
import type { Register, StateDollar } from 'claude-code'

import type { Draft } from '../types'

const GLYPH = 'glyph'
// An emoji is two cells wide.
const GLYPH_COLUMNS = 2
const FIELD = 'note'
const ROWS = 5
const COLUMNS = 60

const DRAFT = { plugin: 'sticky-notes', key: 'draft' } as const
const note = atom({ plugin: 'sticky-notes', key: 'note' } as const, '')
const draft = atom(DRAFT, null as Draft)
const isOpen = atom({ plugin: 'sticky-notes', key: 'isOpen' } as const, false)

// The field is seeded with `note` and holds its own text while typed in: a
// new seed mid-edit would replace that text and move the cursor. So typing
// goes to `draft`, which no drawing reads, and joins `note` only here, at a
// moment the field is not being typed in.
const settle = async ($: StateDollar) => {
  const typed = await read($, draft)
  if (typed === null) return
  await update($, note, () => typed, { lasts: 'transcript' })
  await update($, draft, () => null, { lasts: 'transcript' })
}

export const register: Register = on => {
  // A reload or a resume with the note open: what was typed is the note.
  on('session.start', async ($, e, next) => {
    const started = await next(e)
    await settle($)
    return started
  })

  on('ui.message', async ($, e, next) => {
    if (e.element !== GLYPH) return next(e)
    if (await read($, isOpen)) {
      await update($, isOpen, () => false)
      await settle($)
    } else {
      await settle($)
      await update($, isOpen, () => true)
    }
    return next(e)
  })

  on('ui.render', { component: 'BesidePrompt' }, ($, e, next) => {
    // Only these two surfaces raise the cell, and only their tables have Client.
    if (e.surface !== 'terminal' && e.surface !== 'desktop') return next(e)
    if (e.props.floatColumns < GLYPH_COLUMNS) return next(e)
    const { Box, Client } = $.ui.resolve(e)
    // A cell with a width takes those columns from the prompt, which shortens
    // its two rules. One of width 0 takes none, and the notebook floats from
    // it over the blank end of the footer's last row.
    return (
      <Box width={0} height={1}>
        <Box position="absolute" right={0} bottom={0} width={GLYPH_COLUMNS} height={1}>
          <Client key={GLYPH} module="./glyph.tsx" width={GLYPH_COLUMNS} height={1} />
        </Box>
      </Box>
    )
  })

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    if (e.props.hasSurvey || !(await read($, isOpen))) return next(e)
    const { Box, Input } = $.ui.resolve(e)
    const seed = await read($, note)
    // The border takes two of the band's rows.
    const rows = Math.max(1, Math.min(ROWS, e.props.maxRows - 2))

    return (
      <Box flexDirection="row" width={e.props.bodyColumns}>
        <Box flexGrow={1} />
        <Box width={Math.min(COLUMNS, e.props.bodyColumns)} borderStyle="round" borderColor="warning">
          <Input
            key={FIELD}
            label="📓"
            rows={rows}
            value={seed}
            placeholder="Scratch pad for this session"
            submitLabel="save"
            autoFocus
            // A plain write, not `update`: its retry could land an older
            // keystroke after a newer one.
            onInput={value => {
              void $.state.set(DRAFT, value, { lasts: 'transcript' })
            }}
            onSubmit={async value => {
              await update($, isOpen, () => false)
              await update($, note, () => value, { lasts: 'transcript' })
              await update($, draft, () => null, { lasts: 'transcript' })
            }}
          />
        </Box>
      </Box>
    )
  })
}
