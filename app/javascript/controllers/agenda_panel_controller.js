import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// The day panel over the week of the agenda, on a computer (agenda_weeks/show). It closes as a dialog: a click beside
// it, Escape (and its X link). A click on a link or a control does its own thing: another day shows that day instead.
export default class extends Controller {
  static targets = ["panel"]
  static values = { closeUrl: String }

  // The panel moves by itself (application.tailwind.css): no move of Maison in columns left over from a page before.
  prepare() {
    delete document.documentElement.dataset.houseMove
  }

  closeOutside(event) {
    if (!this.hasPanelTarget || event.button !== 0 || event.defaultPrevented) return
    if (!(event.target instanceof Element) || this.panelTarget.contains(event.target)) return
    if (event.target.closest("a, button, input, select, textarea, label, summary, dialog")) return
    if (document.querySelector("dialog[open]")) return

    this.close()
  }

  // Escape closes it, unless it closes something else (a dialog) or is typed in a field.
  close(event) {
    if (!this.hasCloseUrlValue || !this.closeUrlValue || event?.defaultPrevented) return
    if (document.querySelector("dialog[open]")) return
    if (event?.target instanceof Element && event.target.closest("input, textarea, select, [contenteditable]")) return

    Turbo.visit(this.closeUrlValue, { action: "replace" })
  }
}
