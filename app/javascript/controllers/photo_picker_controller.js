import { Controller } from "@hotwired/stimulus"
import { shrink } from "../lib/photo_shrinker"

// Choosing a photo with a French button instead of the browser's file field ("Choose file", in English). The button
// opens the camera or the gallery (the file input, hidden). The chosen photo is shrunk in the phone first
// (lib/photo_shrinker.js): ten times lighter to send.
// - In the photos of a subject (send: true, the default), the chosen photo is sent at once: one gesture (UX review #35).
//   The button is then disabled, so that a second tap during a long upload does not send a second photo.
// - In a form (send: false), the name of the chosen file shows next to the button, and the form is sent as usual.
// - Sent, a form that stays on the page (refreshed by morphing) is emptied: a morph never empties a file field, so a
//   comment would take the photo again, and the same photo chosen twice would not be seen as a change.
// While the photo goes up, the status says so; if it does not arrive (no network), it says so too and the button
// comes back. Its arrival is told by the page that follows ("Photo ajoutée.").
export default class extends Controller {
  static targets = ["input", "name", "button", "status", "message"]
  static values = { send: { type: Boolean, default: true }, sending: String, failed: String }

  connect() {
    this.form = this.inputTarget.form
    this.started = () => { if (this.inputTarget.files.length) this.show(this.sendingValue, false) }
    // No answer at all (no network, connection lost): said here. An answer, even a refusal, is a page that says why.
    this.ended = (event) => {
      if (event.detail.success) return this.clear()
      if (!event.detail.success && !event.detail.fetchResponse) this.failed()
    }
    this.form?.addEventListener("turbo:submit-start", this.started)
    this.form?.addEventListener("turbo:submit-end", this.ended)
  }

  disconnect() {
    this.form?.removeEventListener("turbo:submit-start", this.started)
    this.form?.removeEventListener("turbo:submit-end", this.ended)
  }

  choose(event) {
    event.preventDefault()
    this.inputTarget.click()
  }

  async chosen() {
    const original = this.inputTarget.files[0]
    if (this.hasNameTarget) this.nameTarget.textContent = original ? original.name : ""
    if (!original) return

    this.disable(true)
    if (this.sendValue) this.show(this.sendingValue, false)
    const file = await shrink(original)
    if (file !== original) this.replace(file)
    if (!this.sendValue) return this.disable(false)

    this.form.requestSubmit()
  }

  clear() {
    this.form.reset()
    if (this.hasNameTarget) this.nameTarget.textContent = ""
  }

  failed() {
    this.show(this.failedValue, true)
    this.disable(false)
  }

  // The shrunk photo in place of the original, in the field the form sends.
  replace(file) {
    try {
      const transfer = new DataTransfer()
      transfer.items.add(file)
      this.inputTarget.files = transfer.files
    } catch {
      // A web view without DataTransfer: the original goes, as before.
    }
  }

  show(text, error) {
    if (!this.hasStatusTarget || !text) return

    this.messageTarget.textContent = text
    this.statusTarget.dataset.state = error ? "error" : "sending"
    this.statusTarget.hidden = false
  }

  disable(disabled) {
    this.buttonTargets.forEach((button) => { button.disabled = disabled })
  }
}
