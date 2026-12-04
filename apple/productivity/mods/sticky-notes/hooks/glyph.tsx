import type { ClientModule } from 'claude-code'

// The cell beside the prompt takes no Button, so the notebook hears the
// pointer itself and asks the hooks module to open or close the note.
const Glyph: ClientModule = (_props, surface) => {
  surface.onPointer(event => {
    if (event.type === 'down') surface.post('toggle')
  })

  return surface.elements.Text({ children: '📓' })
}

export default Glyph
