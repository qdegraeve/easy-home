import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Sends forms in the background, so that several can follow each other without waiting: Turbo Drive cancels a
// submission as soon as the next one starts, which would lose articles typed in a row or boxes checked quickly in
// the shop. On the element around the forms (a form marked data-background-submit-ignore is left to Turbo). Marked
// by the X-Background-Submit header, the server answers 204 and keeps its message for the refresh.
//
// What the gesture changes shows at once, before the answer (the network of a shop is often slow):
// - the `field` target is emptied and keeps the focus, and its text appears faded at the end of the list (a copy of
//   the `pendingTemplate` target in the `pendingList` target) until the list comes back from the server;
// - a form marked data-background-submit-toggle (check, uncheck) turns the aria-pressed of its button, its label, and
//   its _method, so that a second tap undoes the first.
//
// The sendings leave one after the other, in the order of the gestures: the list keeps that order, and each answer
// finds the previous one done. Each waits 15 s at most. One that fails (no network, a server error) is undone on the
// page: a check turns back, the text goes back to the field if it is empty, and the `status` target (an alert) names
// what was not sent.
//
// The list is refreshed by this controller, not by a Turbo visit: it fetches the page and morphs its own element and
// the toasts (the field keeps its focus, and what is being typed stays, see application.js). A visit would reload the
// whole page when offline, cancel a visit of the user, or be dropped while another runs. So the refresh the server
// broadcasts to every member (Shopping::RefreshList) comes here too, and waits like the page's own: never while
// sendings wait (it would turn back checks not sent yet), once after the last one, one at a time, and again if asked
// meanwhile. One that fails leaves the page as it is.
export default class extends Controller {
  static targets = ["field", "pendingTemplate", "pendingList", "status"]
  static values = { failedMessage: String, notAddedMessage: String }

  initialize() {
    this.queue = Promise.resolve()
    this.pending = 0
    this.anySent = false
    this.notAdded = []
    this.refreshing = false
    this.refreshAgain = false
    this.interceptRefresh = (event) => {
      if (event.target.getAttribute("action") === "refresh") event.detail.render = () => this.requestRefresh()
    }
    // A failure stays said until a sending goes through again.
    this.keepStatus = (event) => {
      if (this.notAdded.length > 0 || this.failing) {
        if (this.hasStatusTarget && event.target === this.statusTarget) event.preventDefault()
      }
    }
  }

  connect() {
    document.addEventListener("turbo:before-stream-render", this.interceptRefresh)
    document.addEventListener("turbo:before-morph-element", this.keepStatus)
  }

  disconnect() {
    document.removeEventListener("turbo:before-stream-render", this.interceptRefresh)
    document.removeEventListener("turbo:before-morph-element", this.keepStatus)
  }

  submit(event) {
    const form = event.target
    if (!(form instanceof HTMLFormElement) || "backgroundSubmitIgnore" in form.dataset) return

    event.preventDefault()
    const field = this.fieldTargets.find((target) => form.contains(target))
    const text = field?.value.trim()
    if (field && text === "") return

    const body = new FormData(form)
    const row = field ? this.showPending(field, text) : null
    if ("backgroundSubmitToggle" in form.dataset) this.toggle(form)
    this.pending += 1
    this.queue = this.queue.then(() => this.send(form, body, { field, text, row }))
  }

  showPending(field, text) {
    field.value = ""
    field.focus()
    if (!this.hasPendingTemplateTarget || !this.hasPendingListTarget) return null

    const row = this.pendingTemplateTarget.content.firstElementChild.cloneNode(true)
    row.querySelector("[data-name]").textContent = text
    this.pendingListTarget.append(row)
    return row
  }

  toggle(form) {
    const button = form.querySelector("[aria-pressed]")
    const method = form.querySelector("input[name=_method]")
    const pressed = button.getAttribute("aria-pressed") !== "true"
    button.setAttribute("aria-pressed", String(pressed))
    button.setAttribute("aria-label", pressed ? button.dataset.labelPressed : button.dataset.labelUnpressed)
    if (method) method.value = pressed ? "delete" : "post"
  }

  async send(form, body, added) {
    let sent = false
    try {
      const response = await fetch(form.action, {
        method: "POST",
        body,
        credentials: "same-origin",
        headers: { "X-Background-Submit": "1" },
        signal: AbortSignal.timeout(15000)
      })
      sent = response.ok
    } catch {
      // Offline, or no answer in time.
    }
    if (sent) {
      this.anySent = true
      this.failing = false
      this.notAdded = []
    } else {
      this.undo(form, added)
    }
    this.pending -= 1
    if (this.pending === 0) this.settle()
  }

  // What the page showed in advance is taken back, and the failure said.
  undo(form, { field, text, row }) {
    if ("backgroundSubmitToggle" in form.dataset) this.toggle(form)
    if (field) {
      row?.remove()
      if (field.value === "") field.value = text
      else this.notAdded.push(text)
    }
    this.failing = true
    if (!this.hasStatusTarget) return

    const notAdded = this.notAdded.length > 0 ? ` ${this.notAddedMessageValue} ${this.notAdded.join(", ")}.` : ""
    this.statusTarget.textContent = this.failedMessageValue + notAdded
    this.statusTarget.hidden = false
  }

  // The last sending is answered: the list is refreshed if one of them reached the server, or if a refresh came from
  // another member meanwhile.
  settle() {
    const refresh = this.anySent || this.refreshAgain
    this.anySent = false
    if (refresh) this.requestRefresh()
  }

  requestRefresh() {
    if (this.pending > 0 || this.refreshing) {
      this.refreshAgain = true
      return
    }
    this.refresh()
  }

  async refresh() {
    if (!this.element.isConnected) return
    this.refreshing = true
    this.refreshAgain = false
    try {
      const response = await fetch(document.baseURI, {
        credentials: "same-origin",
        headers: { Accept: "text/html" },
        signal: AbortSignal.timeout(15000)
      })
      if (response.ok) this.render(await response.text())
    } catch {
      // Offline: the page stays as it is, with what failed taken back.
    } finally {
      this.refreshing = false
      if (this.refreshAgain && this.pending === 0) this.refresh()
    }
  }

  render(html) {
    const page = new DOMParser().parseFromString(html, "text/html")
    const list = page.querySelector(`[data-controller~="${this.identifier}"]`)
    if (!list || !this.element.isConnected) return

    Turbo.morphChildren(this.element, list)
    const toasts = document.getElementById("toasts")
    const newToasts = page.getElementById("toasts")
    // A message of this refresh replaces those shown; none leaves them (the "Annuler" of a clearing).
    if (toasts && newToasts?.children.length) Turbo.morphChildren(toasts, newToasts)
  }
}
