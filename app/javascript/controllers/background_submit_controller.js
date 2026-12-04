import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Sends forms in the background, so that several can follow each other without waiting: Turbo Drive cancels a
// submission as soon as the next one starts, which would lose articles typed in a row or boxes checked quickly in
// the shop. On the element around the forms; a `field` target is emptied and keeps the focus as soon as its form is
// sent. Marked by the X-Background-Submit header, the server answers 204 and keeps its message for the refresh.
//
// The sendings leave one after the other, in the order of the gestures: the list keeps that order, and each answer
// finds the previous one done. One that fails (no network in the shop, a server error) puts its text back in the
// field if it is still empty, to be sent again.
//
// Once the last one is answered, the page is refreshed (morphed: the field keeps its focus, and what is being typed
// stays, see application.js). One refresh at a time: starting a visit while another runs would cancel it (an
// AbortError); a refresh asked meanwhile waits for the end of the current one. Turbo's own refresh never interrupts a
// visit of the user (a tap on "Modifier") and does nothing once they have left the list.
export default class extends Controller {
  static targets = ["field"]

  initialize() {
    this.queue = Promise.resolve()
    this.pending = 0
    this.refreshing = false
    this.refreshAgain = false
    this.refreshed = () => {
      this.refreshing = false
      if (this.refreshAgain) this.refresh()
    }
  }

  connect() {
    this.url = document.baseURI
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
    const text = field?.value
    if (field) {
      if (text.trim() === "") return
      field.value = ""
      field.focus()
    }
    this.pending += 1
    this.queue = this.queue.then(() => this.send(form.action, body, field, text))
  }

  async send(url, body, field, text) {
    try {
      const response = await fetch(url, {
        method: "POST",
        body,
        credentials: "same-origin",
        headers: { "X-Background-Submit": "1" }
      })
      if (!response.ok) this.giveBack(field, text)
    } catch {
      this.giveBack(field, text)
    } finally {
      this.pending -= 1
      if (this.pending === 0) this.refresh()
    }
  }

  giveBack(field, text) {
    if (field && field.value === "") field.value = text
  }

  refresh() {
    if (this.refreshing) {
      this.refreshAgain = true
      return
    }
    this.refreshing = true
    this.refreshAgain = false
    Turbo.session.refresh(this.url)
  }
}
