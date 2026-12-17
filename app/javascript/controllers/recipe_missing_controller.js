import { Controller } from "@hotwired/stimulus"

// "Ajouter 2 manquants aux courses" (sheet of a recipe): the button says how many ingredients are ticked, and stays
// disabled while none is. "Tout ajouter" is another button, always there. The labels come from the server (I18n);
// "{count}" in the label of several stands for the number.
export default class extends Controller {
  static targets = ["box", "submit"]
  static values = { none: String, one: String, many: String }

  connect() {
    this.update()
  }

  update() {
    const count = this.boxTargets.filter((box) => box.checked).length

    this.submitTarget.disabled = count === 0
    this.submitTarget.textContent = this.label(count)
  }

  label(count) {
    if (count === 0) return this.noneValue
    if (count === 1) return this.oneValue

    return this.manyValue.replace("{count}", count)
  }
}
