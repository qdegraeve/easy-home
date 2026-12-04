import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Sends forms in the background, so that several can follow each other without waiting: Turbo Drive cancels a
// submission as soon as the next one starts, which would lose articles typed in a row or boxes checked quickly in
// the shop. On the element around the forms; a `field` target is emptied and keeps the focus as soon as its form is
// sent. Marked by the X-Background-Submit header, the server answers 204 and keeps its message for the refresh.
//
// Once every sending has its answer, the page is refreshed (morphed: the field keeps its focus, the keyboard stays
// open). One refresh at a time: starting a visit while another runs would cancel it (an AbortError). A refresh asked
// meanwhile waits for the end of the current one. Turbo's own refresh never interrupts a visit of the user (a tap on
// "Modifier") and does nothing once they have left the list.
export default class extends Controller {
  static targets = ["field"]

  initialize() {
    this.pending = 0
    this.refreshing = false
    this.refreshAgain = false
    this.refreshed = () => {
      this.refreshing = false
      if (this.refreshAgain) this.refresh()
    }
  }

  connect() {
    document.addEventListener("turbo:load", this.refreshed)
  }

  disconnect() {
    document.removeEventListener("turbo:load", this.refreshed)
    this.refreshing = false
  }

  submit(event) {
    const form = event.target
    if (!(form instanceof HTMLFormElement)) return

    event.preventDefault()
    const body = new FormData(form)
    const field = this.fieldTargets.find((target) => form.contains(target))
    if (field) {
      if (field.value.trim() === "") return
      field.value = ""
      field.focus()
    }
    this.send(form.action, body)
  }

  async send(url, body) {
    this.pending += 1
    try {
      await fetch(url, { method: "POST", body, credentials: "same-origin", headers: { "X-Background-Submit": "1" } })
    } catch {
      // Offline or refused: the refresh shows the list as it really is.
    } finally {
      this.pending -= 1
      if (this.pending === 0) this.refresh()
    }
  }

  refresh() {
    if (this.refreshing) {
      this.refreshAgain = true
      return
    }
    this.refreshing = true
    this.refreshAgain = false
    Turbo.session.refresh(window.location.href)
  }
}
