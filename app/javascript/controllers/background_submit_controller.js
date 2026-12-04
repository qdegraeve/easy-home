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
// finds the previous one done. Each waits 15 s at most. A form marked data-background-submit-ignore ("Vider les
// cochés") is left to Turbo, but only once the gestures before it are sent: it would otherwise clear the basket
// before the last checks reach it.
//
// One that fails is undone on the page: a check turns back, the text goes back to the field if it is empty. The
// `status` target (an alert) says it: no network, or a refusal of the server (an expired session redirects); and it
// names the articles that could not go back to the field, until they are added again.
//
// The list is refreshed by this controller, not by a Turbo visit: it fetches the page and morphs its own element and
// the toasts. A visit would reload the whole page when offline, cancel a visit of the user, or be dropped while
// another runs. So the refresh the server broadcasts to every member (Shopping::RefreshList) comes here too, and
// waits like the page's own: never while gestures wait to be sent (it would turn back checks not sent yet, or drop
// faded articles), once after the last one, one at a time, and again if asked meanwhile; a page received while new
// gestures were made is dropped and asked again. One that fails leaves the page as it is. The field keeps its text,
// focused or not. Back on screen (the phone was asleep, the stream missed what others did), the list is refreshed.
//
// An answer can name an element to show for a few seconds (X-Background-Reveal: its id), kept through refreshes: the
// stores offered for an article added without one ("Ranger chez …"). A new article, or a tap inside it, hides it.
export default class extends Controller {
  static targets = ["field", "pendingTemplate", "pendingList", "status"]
  static values = { offlineMessage: String, refusedMessage: String, notAddedMessage: String }

  initialize() {
    this.queue = Promise.resolve()
    this.pending = 0
    this.anySent = false
    this.failure = null
    this.notAdded = []
    this.heldForm = null
    this.revealed = null
    this.refreshing = false
    this.refreshAgain = false
    this.interceptRefresh = (event) => {
      if (event.target.getAttribute("action") === "refresh") event.detail.render = () => this.requestRefresh()
    }
    this.keepState = (event) => {
      if (this.hasStatusTarget && event.target === this.statusTarget && !this.statusTarget.hidden) {
        event.preventDefault()
      }
    }
    this.keepText = (event) => {
      if (event.detail.attributeName === "value" && this.fieldTargets.includes(event.target)) event.preventDefault()
    }
    this.backOnScreen = () => {
      if (document.visibilityState === "visible") this.requestRefresh()
    }
  }

  connect() {
    document.addEventListener("turbo:before-stream-render", this.interceptRefresh)
    document.addEventListener("turbo:before-morph-element", this.keepState)
    document.addEventListener("turbo:before-morph-attribute", this.keepText)
    document.addEventListener("visibilitychange", this.backOnScreen)
  }

  disconnect() {
    clearTimeout(this.revealTimer)
    document.removeEventListener("turbo:before-stream-render", this.interceptRefresh)
    document.removeEventListener("turbo:before-morph-element", this.keepState)
    document.removeEventListener("turbo:before-morph-attribute", this.keepText)
    document.removeEventListener("visibilitychange", this.backOnScreen)
  }

  submit(event) {
    const form = event.target
    if (!(form instanceof HTMLFormElement)) return
    if ("backgroundSubmitIgnore" in form.dataset) return this.hold(event, form)

    event.preventDefault()
    const field = this.fieldTargets.find((target) => form.contains(target))
    if (field || this.revealedElement()?.contains(form)) this.hide()
    const text = field?.value.trim()
    if (field && text === "") return

    const body = new FormData(form)
    const row = field ? this.showPending(field, text) : null
    if ("backgroundSubmitToggle" in form.dataset) this.toggle(form)
    this.pending += 1
    this.queue = this.queue.then(() => this.send(form, body, { field, text, row }))
  }

  // A form left to Turbo waits for the gestures before it.
  hold(event, form) {
    if (this.pending === 0) return
    event.preventDefault()
    this.heldForm = form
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
    let failure = null
    try {
      const response = await fetch(form.action, {
        method: "POST",
        body,
        credentials: "same-origin",
        headers: { "X-Background-Submit": "1" },
        signal: AbortSignal.timeout(15000)
      })
      if (!response.ok || response.redirected) failure = "refused"
      else this.reveal(response.headers.get("X-Background-Reveal"))
    } catch {
      failure = "offline"
    }
    if (failure) {
      this.undo(form, added, failure)
    } else {
      this.anySent = true
      this.failure = null
      if (added.field) this.notAdded = this.notAdded.filter((text) => text !== added.text)
      this.showStatus()
    }
    this.pending -= 1
    if (this.pending === 0) this.settle()
  }

  // What the page showed in advance is taken back, and the failure said.
  undo(form, { field, text, row }, failure) {
    if ("backgroundSubmitToggle" in form.dataset) this.toggle(form)
    if (field) {
      row?.remove()
      if (field.value === "") field.value = text
      else this.notAdded.push(text)
    }
    this.failure = failure
    this.showStatus()
  }

  showStatus() {
    if (!this.hasStatusTarget) return

    const failure = { offline: this.offlineMessageValue, refused: this.refusedMessageValue }[this.failure]
    const notAdded = this.notAdded.length > 0 ? `${this.notAddedMessageValue} ${this.notAdded.join(", ")}.` : ""
    const message = [failure, notAdded].filter(Boolean).join(" ")
    this.statusTarget.textContent = message
    this.statusTarget.hidden = message === ""
  }

  // The last gesture is answered: a held form goes (Turbo refreshes the page after it); otherwise the list is
  // refreshed if one of them reached the server, or if a refresh came from another member meanwhile.
  settle() {
    const refresh = this.anySent || this.refreshAgain
    this.anySent = false
    if (this.heldForm) {
      const form = this.heldForm
      this.heldForm = null
      this.refreshAgain = false
      form.requestSubmit()
    } else if (refresh) {
      this.requestRefresh()
    }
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
      const html = response.ok ? await response.text() : null
      // Gestures made meanwhile are not in this page: it would take them back.
      if (this.pending > 0) this.refreshAgain = true
      else if (html) this.render(html)
    } catch {
      // Offline: the page stays as it is, with what failed taken back.
    } finally {
      this.refreshing = false
      if (this.refreshAgain && this.pending === 0) this.refresh()
    }
  }

reveal(id) {
  if (!id) return
  this.hide()
  this.revealed = id
  this.revealTimer = setTimeout(() => this.hide(), 8000)
  this.showRevealed()
}

hide() {
  clearTimeout(this.revealTimer)
  const element = this.revealedElement()
  if (element) element.hidden = true
  this.revealed = null
}

revealedElement() {
  return this.revealed ? document.getElementById(this.revealed) : null
}

showRevealed() {
  const element = this.revealedElement()
  if (element) element.hidden = false
}

  render(html) {
    const page = new DOMParser().parseFromString(html, "text/html")
    const list = page.querySelector(`[data-controller~="${this.identifier}"]`)
    if (!list || !this.element.isConnected) return

    Turbo.morphChildren(this.element, list)
    this.showRevealed()
    const toasts = document.getElementById("toasts")
    const newToasts = page.getElementById("toasts")
    // A message of this refresh replaces those shown; none leaves them (the "Annuler" of a clearing).
    if (toasts && newToasts?.children.length) Turbo.morphChildren(toasts, newToasts)
  }
}
