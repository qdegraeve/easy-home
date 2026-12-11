import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Escape leads one level up (Ui::SplitComponent), unless it closes something else (a dialog) or is typed in a field.
export default class extends Controller {
  static values = { url: String }

  up(event) {
    if (event.defaultPrevented) return
    if (document.querySelector("dialog[open]")) return
    if (event.target instanceof Element && event.target.closest("input, textarea, select, [contenteditable]")) return

    Turbo.visit(this.urlValue, { action: "replace" })
  }
}
