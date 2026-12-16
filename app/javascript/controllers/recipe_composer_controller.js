import { Controller } from "@hotwired/stimulus"

// A new recipe in two parts (the original text, the recipe): on a phone, two tabs, one part shown at a time; a
// transcription (a Turbo Stream that replaces the draft) shows the recipe by itself. A new transcription over a recipe
// already filled asks first, with the confirmation of the app (data-turbo-confirm, set only when there is something
// to lose).
export default class extends Controller {
  static targets = ["tab", "panel", "draft", "field"]
  static values = { tab: { type: String, default: "text" }, confirmMessage: String, confirmButton: String }

  tabValueChanged() {
    for (const tab of this.tabTargets) {
      tab.setAttribute("aria-selected", String(tab.dataset.tab === this.tabValue))
    }
    for (const panel of this.panelTargets) {
      panel.classList.toggle("max-md:hidden", panel.dataset.panel !== this.tabValue)
    }
  }

  show({ params: { tab } }) {
    this.tabValue = tab
  }

  // After a transcription, the recipe from its top: what was found and what to check are said there.
  draftTargetConnected(draft) {
    if (draft.dataset.transcribed !== "true") return

    this.tabValue = "recipe"
    if (window.matchMedia?.("(max-width: 47.99rem)").matches) this.element.scrollIntoView?.({ block: "start" })
  }

  // On the submit of the transcription, before Turbo reads its confirmation.
  confirmReplacement(event) {
    const form = event.currentTarget

    if (this.draftFilled()) {
      form.dataset.turboConfirm = this.confirmMessageValue
      form.dataset.confirmButton = this.confirmButtonValue
    } else {
      delete form.dataset.turboConfirm
    }
  }

  draftFilled() {
    return this.fieldTargets.some((field) => field.value.trim() !== "")
  }
}
