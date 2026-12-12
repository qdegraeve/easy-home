import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// The day panel over the week of the agenda, on a computer (agenda_weeks/show), and the day sheet over the month, on a
// phone (agenda_months/show). It closes as a dialog: a click beside
// it, Escape (and its X link). A click on a link or a control does its own thing: another day shows that day instead.
export default class extends Controller {
  static targets = ["panel"]
  static values = { closeUrl: String }

  // As a dialog, it takes the focus: its title, when it can be focused, is read first.
  panelTargetConnected(panel) {
    if (this.shown) panel.querySelector("h2[tabindex]")?.focus()
  }

  closeOutside(event) {
    if (!this.shown || event.button !== 0 || event.defaultPrevented) return
    if (!(event.target instanceof Element) || this.panelTarget.contains(event.target)) return
    if (event.target.closest("a, button, input, select, textarea, label, summary, dialog")) return
    if (document.querySelector("dialog[open]")) return

    this.close()
  }

  // Escape closes it, unless it closes something else (a dialog) or is typed in a field.
  close(event) {
    if (!this.shown || !this.closeUrlValue || event?.defaultPrevented) return
    if (document.querySelector("dialog[open]")) return
    if (event?.target instanceof Element && event.target.closest("input, textarea, select, [contenteditable]")) return

    Turbo.visit(this.closeUrlValue, { action: "replace" })
  }

  // Hidden at this width (the day of the month, a dialog of its own on a computer): nothing to close.
  get shown() {
    return this.hasPanelTarget && this.panelTarget.getClientRects().length > 0
  }
}
