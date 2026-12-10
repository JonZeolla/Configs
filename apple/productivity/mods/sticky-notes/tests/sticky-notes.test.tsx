import { expect, test } from 'claude-code/testing'
import type { On } from 'claude-code'

const BESIDE = {
  plugin: 'sticky-notes',
  component: 'BesidePrompt',
  surface: 'terminal',
  props: { maxColumns: 10, floatRows: 10, floatColumns: 80, isWorking: false, view: {} },
} as const

const BAND = {
  plugin: 'sticky-notes',
  component: 'AbovePrompt',
  surface: 'terminal',
  props: {
    hasSurvey: false,
    isCollapsed: false,
    isWorking: false,
    maxRows: 10,
    bodyColumns: 80,
    scroll: { offset: 0, bodyRows: 10 },
    view: {},
  },
} as const

const PANE = {
  plugin: 'sticky-notes',
  component: 'Pane',
  requestId: 'note',
  surface: 'terminal',
  props: {
    title: 'Scratch pad',
    isFocused: true,
    bodyColumns: 60,
    placement: 'dock',
    scroll: { offset: 0, bodyRows: 20 },
    view: {},
  },
} as const

// Stands for the engine's panes: a wide terminal places one, a narrow one
// leaves it open but undrawn.
const panes = (on: On, isPlaced: boolean) => {
  const opens: { id: string; focus?: true }[] = []
  let isOpen = false
  on('ui.open', (_, e) => {
    opens.push(e)
    isOpen = true
    return { value: isPlaced ? { isPlaced } : { isPlaced, reason: 'too narrow' } }
  })
  on('ui.close', () => {
    isOpen = false
    return { value: undefined }
  })
  on('ui.panes', () => ({
    value: isOpen ? [{ id: 'note', title: '', isShown: isPlaced, isFocused: isPlaced, isPlaced }] : [],
  }))
  return { opens, isOpen: () => isOpen }
}

const CLICK = { type: 'down', x: 0, y: 0, button: 'left' } as const

test('a click opens the note in a pane that takes the keyboard, and a second one keeps what was typed', async ($, on) => {
  const engine = panes(on, true)
  const glyph = await $.ui.mount(BESIDE)
  await glyph.pointer(CLICK)
  expect(engine.opens.length).toBe(1)
  expect(engine.opens[0]?.focus).toBe(true)

  let pane = await $.ui.mount(PANE)
  expect((await pane.find({ key: 'note' }))?.props.autoFocus).toBe(true)
  await pane.input({ key: 'note', text: 'milk', kind: 'change' })
  await pane.unmount()
  // The band stays empty while the pane has the note.
  const band = await $.ui.mount(BAND)
  expect(await band.find({ type: 'Input' })).toBeUndefined()
  await band.unmount()

  await glyph.pointer(CLICK)
  expect(engine.isOpen()).toBe(false)

  await glyph.pointer(CLICK)
  pane = await $.ui.mount(PANE)
  expect((await pane.find({ key: 'note' }))?.props.value).toBe('milk')
  await pane.unmount()
  await glyph.unmount()
})

test('Enter in the pane saves the note and closes it', async ($, on) => {
  const engine = panes(on, true)
  const glyph = await $.ui.mount(BESIDE)
  await glyph.pointer(CLICK)
  let pane = await $.ui.mount(PANE)
  await pane.input({ key: 'note', text: 'eggs\nflour' })
  expect(engine.isOpen()).toBe(false)
  await pane.unmount()

  await glyph.pointer(CLICK)
  pane = await $.ui.mount(PANE)
  expect((await pane.find({ key: 'note' }))?.props.value).toBe('eggs\nflour')
  await pane.unmount()
  await glyph.unmount()
})

test('in a narrow terminal, a click on the notebook opens the note, and a second one keeps what was typed', async ($, on) => {
  panes(on, false)
  const glyph = await $.ui.mount(BESIDE)
  expect((await glyph.find({ type: 'Text', in: 'glyph' }))?.text).toBe('📓')

  let band = await $.ui.mount(BAND)
  expect(await band.find({ type: 'Input' })).toBeUndefined()
  await band.unmount()

  await glyph.pointer(CLICK)
  band = await $.ui.mount(BAND)
  expect((await band.find({ key: 'note' }))?.props.value).toBe('')
  await band.input({ key: 'note', text: 'm', kind: 'change' })
  await band.input({ key: 'note', text: 'milk', kind: 'change' })
  // Typing hands the field no new seed.
  expect((await band.find({ key: 'note' }))?.props.value).toBe('')
  await band.unmount()

  await glyph.pointer(CLICK)
  band = await $.ui.mount(BAND)
  expect(await band.find({ type: 'Input' })).toBeUndefined()
  await band.unmount()

  await glyph.pointer(CLICK)
  band = await $.ui.mount(BAND)
  expect((await band.find({ key: 'note' }))?.props.value).toBe('milk')
  await band.unmount()
  await glyph.unmount()
})

test('in a narrow terminal, Enter saves the note and closes it', async ($, on) => {
  panes(on, false)
  const glyph = await $.ui.mount(BESIDE)
  await glyph.pointer(CLICK)
  let band = await $.ui.mount(BAND)
  await band.input({ key: 'note', text: 'eggs\nflour' })
  expect(await band.find({ type: 'Input' })).toBeUndefined()
  await band.unmount()

  await glyph.pointer(CLICK)
  band = await $.ui.mount(BAND)
  expect((await band.find({ key: 'note' }))?.props.value).toBe('eggs\nflour')
  await band.unmount()
  await glyph.unmount()
})

test('what was typed before a reload is the note after it', async ($, on) => {
  panes(on, false)
  on('session.start', (_, e) => ({ cwd: e.cwd }))

  const glyph = await $.ui.mount(BESIDE)
  await glyph.pointer(CLICK)
  let band = await $.ui.mount(BAND)
  await band.input({ key: 'note', text: 'half a thought', kind: 'change' })
  await band.unmount()

  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  band = await $.ui.mount(BAND)
  expect((await band.find({ key: 'note' }))?.props.value).toBe('half a thought')
  await band.unmount()
  await glyph.unmount()
})

test('the notebook takes no columns from the prompt', async $ => {
  const glyph = await $.ui.mount(BESIDE)
  // The cell is the Box of width 0; the notebook floats from it.
  const boxes = await glyph.findAll({ type: 'Box' })
  expect(boxes.map(box => box.props.width)).toContain(0)
  expect(boxes.find(box => box.props.position === 'absolute')?.props.width).toBe(2)
  await glyph.unmount()
})

test('with no room to float in the notebook is left out', async $ => {
  const glyph = await $.ui.mount({ ...BESIDE, props: { ...BESIDE.props, floatColumns: 1 } })
  expect(await glyph.find({ type: 'Client' })).toBeUndefined()
  await glyph.unmount()
})
