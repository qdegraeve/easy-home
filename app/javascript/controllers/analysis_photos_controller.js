import { Controller } from "@hotwired/stimulus"
import { shrink } from "../lib/photo_shrinker"

// Photos of a new analysis: chosen among the plant's photos (check boxes) and/or taken on the spot. Each tap on
// "Prendre une photo" adds one photo (the camera gives one at a time), previewed in the grid with a button to take it
// back. Its file field goes into the preview, and a fresh empty one waits for the next photo: the form sends them all,
// without DataTransfer (missing in some web views) to gather files. The photo is shrunk first (lib/photo_shrinker.js).
// Once the analysis has as many photos as it can take, checked ones included, the button and the unchecked boxes are
// disabled: one more would make the server refuse the form, and the photos taken would be lost.
export default class extends Controller {
  static targets = ["input", "button", "full", "template", "preview", "checkbox"]
  static values = { max: Number }

  connect() {
    this.refresh()
  }

  choose() {
    this.inputTarget.click()
  }

  async chosen() {
    const input = this.inputTarget
    const original = input.files[0]
    if (!original) return

    // The copy keeps the id (its label) and the targets, emptied (Chrome copies the chosen file); the filled field
    // becomes a plain field of the form.
    const fresh = input.cloneNode()
    fresh.value = ""
    input.replaceWith(fresh)
    input.removeAttribute("id")
    input.removeAttribute("data-analysis-photos-target")
    input.removeAttribute("data-action")

    const preview = this.templateTarget.content.firstElementChild.cloneNode(true)
    preview.querySelector("img").src = URL.createObjectURL(original)
    preview.append(input)
    this.buttonTarget.closest("li").after(preview) // the newest first, as the plant's photos

    const file = await shrink(original)
    if (file !== original) this.#replace(input, file)
  }

  remove(event) {
    const preview = event.target.closest("[data-analysis-photos-target=preview]")
    URL.revokeObjectURL(preview.querySelector("img").src)
    preview.remove()
  }

  refresh() {
    const full = this.checkboxTargets.filter((box) => box.checked).length + this.previewTargets.length >= this.maxValue
    this.buttonTarget.disabled = full
    this.checkboxTargets.forEach((box) => { box.disabled = full && !box.checked }) // a disabled box is not sent
    this.fullTarget.hidden = !full
  }

  previewTargetConnected() {
    this.refresh()
  }

  previewTargetDisconnected() {
    this.refresh()
  }

  // The shrunk photo in place of the original, in the field the form sends.
  #replace(input, file) {
    try {
      const transfer = new DataTransfer()
      transfer.items.add(file)
      input.files = transfer.files
    } catch {
      // A web view without DataTransfer: the original goes.
    }
  }
}
