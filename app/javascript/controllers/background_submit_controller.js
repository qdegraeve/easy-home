import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Sends forms in the background, so that several can follow each other without waiting: Turbo Drive cancels a
// submission as soon as the next one starts, which would lose articles typed in a row or boxes checked quickly in
// the shop. On the element around the forms. Marked by the X-Background-Submit header, the server answers 204 and
// keeps its message for the refresh.
//
// What the gesture changes shows at once, before the answer (the network of a shop is often slow):
// - the `field` target is emptied and keeps the focus, and its text appears faded at the end of the list (a copy of
//   the `pendingTemplate` target in the `pendingList` target) until the list comes back from the server;
// - a form marked data-background-submit-toggle (check, uncheck) turns the aria-pressed of its button, its label, and
//   its _method, so that a second tap undoes the first.
//
// The sendings leave one after the other, in the order of the gestures: the list keeps that order, and each answer
// finds the previous one done. One that fails (no network in the shop, a server error) puts its text back in the
// field if it is still empty, to be sent again.
//
// The refresh the server broadcasts to every member (Shopping::RefreshList) comes here too: Turbo merges it with this
// page's own (both are debounced). Arriving while sendings are still waiting, it leaves the faded articles in place.
//
// Once the last one is answered, the page is refreshed (morphed: the field keeps its focus, and what is being typed
// stays, see application.js). One refresh at a time: starting a visit while another runs would cancel it (an
// AbortError); a refresh asked meanwhile waits for the end of the current one. Turbo's own refresh never interrupts a
// visit of the user (a tap on "Modifier").
export default class extends Controller {
  static targets = ["field", "pendingTemplate", "pendingList"]

  initialize() {
    this.queue = Promise.resolve()
    this.pending = 0
    this.refreshing = false
    this.refreshAgain = false
    this.refreshed = () => {
      this.refreshing = false
      if (this.refreshAgain) this.refresh()
    }
    this.keepPending = (event) => {
      const waiting = this.pending > 0 && this.hasPendingListTarget
      if (waiting && event.target === this.pendingListTarget) event.preventDefault()
    }
  }

  connect() {
    document.addEventListener("turbo:load", this.refreshed)
    document.addEventListener("turbo:before-morph-element", this.keepPending)
  }

  disconnect() {
    document.removeEventListener("turbo:load", this.refreshed)
    document.removeEventListener("turbo:before-morph-element", this.keepPending)
    this.refreshing = false
  }

  submit(event) {
    const form = event.target
    if (!(form instanceof HTMLFormElement)) return

    event.preventDefault()
    const field = this.fieldTargets.find((target) => form.contains(target))
    const text = field?.value
    if (field && text.trim() === "") return

    const body = new FormData(form)
    if (field) this.showPending(field, text)
    if ("backgroundSubmitToggle" in form.dataset) this.toggle(form)
    this.pending += 1
    this.queue = this.queue.then(() => this.send(form.action, body, field, text))
  }

  showPending(field, text) {
    field.value = ""
    field.focus()
    if (!this.hasPendingTemplateTarget || !this.hasPendingListTarget) return

    const row = this.pendingTemplateTarget.content.firstElementChild.cloneNode(true)
    row.querySelector("[data-name]").textContent = text.trim()
    this.pendingListTarget.append(row)
  }

  toggle(form) {
    const button = form.querySelector("[aria-pressed]")
    const method = form.querySelector("input[name=_method]")
    const pressed = button.getAttribute("aria-pressed") !== "true"
    button.setAttribute("aria-pressed", String(pressed))
    button.setAttribute("aria-label", pressed ? button.dataset.labelPressed : button.dataset.labelUnpressed)
    if (method) method.value = pressed ? "delete" : "post"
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

  // Only while the list is shown: after a tap on "Modifier", its sheet must not be reloaded.
  refresh() {
    if (!this.element.isConnected) return
    if (this.refreshing) {
      this.refreshAgain = true
      return
    }
    this.refreshing = true
    this.refreshAgain = false
    Turbo.session.refresh(document.baseURI)
  }
}
