import { Controller } from "@hotwired/stimulus"

// A value of the practical information (household_infos/_info): "Afficher" reveals a sensitive one in place of its
// mask, "Copier" puts it in the clipboard and says so on the button for a moment.
export default class extends Controller {
  static targets = ["value", "mask", "toggle", "copy"]
  static values = { copied: String }

  toggle() {
    const shown = this.valueTarget.classList.toggle("hidden") === false
    if (this.hasMaskTarget) this.maskTarget.classList.toggle("hidden", shown)
    this.toggleTarget.setAttribute("aria-expanded", String(shown))
    this.toggleTarget.textContent = shown ? this.toggleTarget.dataset.hideLabel : this.toggleTarget.dataset.showLabel
  }

  async copy() {
    await navigator.clipboard.writeText(this.valueTarget.textContent.trim())
    const label = this.copyTarget.textContent
    this.copyTarget.textContent = this.copiedValue
    setTimeout(() => { this.copyTarget.textContent = label }, 2000)
  }
}