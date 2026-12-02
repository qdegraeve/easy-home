import { Controller } from "@hotwired/stimulus"

// A value of the practical information (household_infos/_info): "Afficher" reveals a sensitive one in place of its
// mask, "Copier" puts it in the clipboard and says so on the button for a moment.
export default class extends Controller {
  static targets = ["value", "mask", "toggle", "copy", "status"]
  static values = { copied: String }

  toggle() {
    const shown = this.valueTarget.classList.toggle("hidden") === false
    if (this.hasMaskTarget) this.maskTarget.classList.toggle("hidden", shown)
    this.toggleTarget.setAttribute("aria-expanded", String(shown))
    this.toggleTarget.textContent = shown ? this.toggleTarget.dataset.hideLabel : this.toggleTarget.dataset.showLabel
  }

  connect() {
    this.label = this.copyTarget.textContent
  }

  // Said on the button and to screen readers (a live region); a second tap restarts the delay.
  async copy() {
    try {
      await navigator.clipboard.writeText(this.valueTarget.textContent.trim())
    } catch {
      return // no clipboard (an old browser, a denied permission): the value stays to select by hand
    }
    this.copyTarget.textContent = this.copiedValue
    if (this.hasStatusTarget) this.statusTarget.textContent = this.copiedValue
    clearTimeout(this.timer)
    this.timer = setTimeout(() => {
      this.copyTarget.textContent = this.label
      if (this.hasStatusTarget) this.statusTarget.textContent = ""
    }, 2000)
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}