import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import WaitingChecks from "../lib/waiting_checks"

// Sends forms in the background, so that several can follow each other without waiting: Turbo Drive cancels a
// submission as soon as the next one starts, which would lose articles typed in a row or boxes checked quickly in
// the shop. On the element around the forms. Marked by the X-Background-Submit header, the server answers 204 and
// keeps its message for the refresh.
//
// What the gesture changes shows at once, before the answer (the network of a shop is often slow):
// - the `field` target is emptied and keeps the focus, and its text appears faded at the end of the list (a copy of
//   the `pendingTemplate` target in the `pendingList` target) until the list comes back from the server;
// - a form marked data-background-submit-toggle (check, uncheck) turns the aria-pressed of its button, its label, and
//   its _method, so that a second tap undoes the first;
// - a form marked data-background-submit-remove (the bin of a row) hides its row.
//
// The sendings leave one after the other, in the order of the gestures: the list keeps that order, and each answer
// finds the previous one done. Each waits 15 s at most. A form marked data-background-submit-ignore ("Vider les
// cochés") is left to Turbo, but only once the gestures before it are sent: it would otherwise clear the basket
// before the last checks reach it.
//
// A check never fails: the shop often has no network. Kept on the phone (lib/waiting_checks.js), it stays checked on
// the page, even after a refresh, and goes when the network is back (online, back on screen, every 20 s, the page
// opened again, an answer of the server other than a refusal); the `waiting` targets say how many wait. Only a check
// refused (the article taken out meanwhile: 403, 404, 410) is forgotten. The number of the basket follows the page at
// once: each change of the checks sends background-submit:counted (basket_controller.js). "Vider le panier" waits for
// them, and is not sent when they cannot go: it would clear a basket without them.
//
// Another one that fails is undone on the page: the text goes back to the field if it is empty. The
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
// An article added without a store gets the stores in its row for a few seconds, "Où l'acheter ?" (the answer names
// it: X-Background-Place). One copy of the `placeTemplate` target, put back after each refresh, said by the
// `announcer` target; its time stops while the focus is inside. A new article, or a tap in it, takes it away.
// Copied forms carry no CSRF token of their own: every sending carries the page's in a header.
export default class extends Controller {
  static targets = ["field", "pendingTemplate", "pendingList", "status", "waiting", "placeTemplate", "announcer"]
  static values = {
    offlineMessage: String,
    refusedMessage: String,
    notAddedMessage: String,
    waitingOneMessage: String,
    waitingOtherMessage: String,
    storageKey: String
  }

  initialize() {
    this.queue = Promise.resolve()
    this.pending = 0
    this.anySent = false
    this.failure = null
    this.notAdded = []
    this.heldForm = null
    this.waiting = new WaitingChecks(this.storageKeyValue)
    this.offline = false
    this.checksQueued = false
    this.placeId = null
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
      if (document.visibilityState !== "visible") return

      this.#queueChecks()
      this.requestRefresh()
    }
    this.backOnline = () => this.#queueChecks()
    // A page refreshed by Turbo (after "Vider le panier", "Annuler") does not know the checks waiting either.
    this.afterMorph = () => this.#showChecks()
  }

  connect() {
    document.addEventListener("turbo:before-stream-render", this.interceptRefresh)
    document.addEventListener("turbo:before-morph-element", this.keepState)
    document.addEventListener("turbo:before-morph-attribute", this.keepText)
    document.addEventListener("visibilitychange", this.backOnScreen)
    window.addEventListener("online", this.backOnline)
    document.addEventListener("turbo:morph", this.afterMorph)
    // After the other controllers of the page (the basket) are connected: they hear the number.
    queueMicrotask(() => {
      if (!this.element.isConnected) return

      this.#showChecks()
      this.#queueChecks()
    })
  }

  disconnect() {
    clearTimeout(this.placeTimer)
    clearTimeout(this.retryTimer)
    window.removeEventListener("online", this.backOnline)
    document.removeEventListener("turbo:morph", this.afterMorph)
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
    if ("backgroundSubmitToggle" in form.dataset) return this.#check(form)

    const field = this.fieldTargets.find((target) => form.contains(target))
    if (field || this.#placeGroup()?.contains(form)) this.#withdrawPlace()
    const text = field?.value.trim()
    if (field && text === "") return
    const value = this.#changedValue(form)
    if (value === undefined) return

    const body = new FormData(form)
    const row = field ? this.showPending(field, text) : null
    if ("backgroundSubmitRemove" in form.dataset) this.#rowOf(form).hidden = true
    this.#countBasket()
    this.pending += 1
    this.element.setAttribute("aria-busy", "true") // for assistive technologies: the list is being saved
    this.queue = this.queue.then(() => this.send(form, body, { field, text, row, value }))
  }

  // A field saved when left (the quantity of a row): Enter submits it too, and only a changed value is sent.
  submitChanged(event) {
    event.target.form.requestSubmit()
  }

  // A form left to Turbo waits for the gestures before it.
  hold(event, form) {
    this.#queueChecks()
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
    const { response, failure } = await this.#post(form.action, body)
    if (!failure) this.#offerPlace(response.headers.get("X-Background-Place"))
    if (failure) {
      this.undo(form, added, failure)
    } else {
      this.anySent = true
      this.failure = null
      if (added.field) this.notAdded = this.notAdded.filter((text) => text !== added.text)
      if (added.value !== null) form.dataset.backgroundSubmitSaved = added.value
      this.showStatus()
    }
    this.#sent()
  }

  // What the page showed in advance is taken back, and the failure said.
  undo(form, { field, text, row, value }, failure) {
    if ("backgroundSubmitRemove" in form.dataset) this.#rowOf(form).hidden = false
    if (value !== null) this.#restoreSaved(form, value)
    if (field) {
      row?.remove()
      if (field.value === "") field.value = text
      else this.notAdded.push(text)
    }
    this.failure = failure
    this.#countBasket()
    this.showStatus()
  }

  showStatus() {
    if (!this.hasStatusTarget) return

    const failure = { offline: this.offlineMessageValue, refused: this.refusedMessageValue }[this.failure]
    const notAdded = this.notAdded.length > 0 ? `${this.notAddedMessageValue} ${this.notAdded.join(", ")}.` : ""
    const message = [failure, notAdded].filter(Boolean).join(" ")
    this.statusTarget.textContent = message
    this.statusTarget.hidden = message === ""
    if (message) this.dispatch("failed")
  }

  // The last gesture is answered: a held form goes (Turbo refreshes the page after it); otherwise the list is
  // refreshed if one of them reached the server, or if a refresh came from another member meanwhile.
  settle() {
    const refresh = this.anySent || this.refreshAgain
    this.anySent = false
    if (this.heldForm && this.waiting.size > 0) {
      this.heldForm = null
      this.failure = "offline"
      this.showStatus()
      if (refresh) this.requestRefresh()
    } else if (this.heldForm) {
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

  // Kept first: on the phone until the server has it. Shown at once, and sent after the gestures before it.
  #check(form) {
    this.waiting.keep(form.action, form.querySelector("input[name=_method]").value)
    this.toggle(form)
    this.#countBasket()
    this.#showWaiting()
    this.#queueChecks()
  }

  // One sending of the checks waits in the queue at most: each takes them all.
  #queueChecks() {
    if (this.waiting.size === 0 || this.checksQueued || !this.element.isConnected) return

    this.checksQueued = true
    this.pending += 1
    this.element.setAttribute("aria-busy", "true")
    this.queue = this.queue.then(() => this.#sendChecks())
  }

  // The checks waiting, one after the other, until the network fails again: they wait 20 s more then. A refused one
  // (the article taken out meanwhile) is forgotten, and the refresh shows the list as the server has it.
  async #sendChecks() {
    this.checksQueued = false
    clearTimeout(this.retryTimer)
    try {
      await this.#sendEachCheck()
      this.#showWaiting()
      this.showStatus()
    } finally {
      this.#sent()
    }
  }

  async #sendEachCheck() {
    let refused = false
    for (const [url, method] of this.waiting.entries()) {
      const body = new FormData()
      body.append("_method", method)
      const { response } = await this.#post(url, body)
      if (!this.element.isConnected) return

      if (response && !response.redirected && [403, 404, 410].includes(response.status)) {
        refused = true
      } else if (!response || !response.ok || response.redirected) {
        // No network, a server restarting, a login page: it waits.
        this.offline = true
        this.retryTimer = setTimeout(() => this.#queueChecks(), 20000)
        return
      }

      this.offline = false
      this.waiting.forget(url, method)
      this.anySent = true
      this.failure = refused ? "refused" : null
    }
  }

  async #post(url, body) {
    try {
      const response = await fetch(url, {
        method: "POST",
        body,
        credentials: "same-origin",
        headers: { "X-Background-Submit": "1", "X-CSRF-Token": this.#csrfToken() },
        signal: AbortSignal.timeout(15000)
      })
      return { response, failure: !response.ok || response.redirected ? "refused" : null }
    } catch {
      return { response: null, failure: "offline" }
    }
  }

  #sent() {
    this.pending -= 1
    if (this.pending > 0) return

    this.element.removeAttribute("aria-busy")
    this.settle()
  }

  // The page from the server does not know the checks waiting: they are shown again on it.
  #applyWaiting() {
    const forms = this.element.querySelectorAll("form[data-background-submit-toggle]")
    this.waiting.entries().forEach(([url, method]) => {
      forms.forEach((form) => {
        const pressed = form.querySelector("[aria-pressed]").getAttribute("aria-pressed") === "true"
        if (form.action === url && pressed !== (method === "post")) this.toggle(form)
      })
    })
  }

  #showChecks() {
    this.#applyWaiting()
    this.#countBasket()
    this.#showWaiting()
  }

  #countBasket() {
    const forms = [...this.element.querySelectorAll("form[data-background-submit-toggle]")]
    const count = forms.filter((form) => {
      return !this.#rowOf(form).hidden && form.querySelector("[aria-pressed=true]")
    }).length
    this.dispatch("counted", { detail: { count } })
  }

  #showWaiting() {
    const count = this.offline ? this.waiting.size : 0
    const message = count === 1 ? this.waitingOneMessageValue : this.waitingOtherMessageValue
    this.waitingTargets.forEach((waiting) => {
      waiting.textContent = count > 0 ? message.replace("COUNT", count) : ""
      waiting.hidden = count === 0
    })
  }

  #offerPlace(id) {
    if (!id || !this.hasPlaceTemplateTarget) return

    this.#withdrawPlace()
    this.placeId = id
    this.#showPlace()
  }

  // Into the row of the article, once it is there (after the refresh that brings it), and again after each refresh.
  #showPlace() {
    const row = this.placeId && document.getElementById(`shopping_item_${this.placeId}`)
    if (!row || row.querySelector("[data-place]")) return

    const group = this.placeTemplateTarget.content.firstElementChild.cloneNode(true)
    const label = this.placeTemplateTarget.dataset.label.replace("ITEM_NAME", row.dataset.name)
    const url = this.placeTemplateTarget.dataset.url.replace("ITEM_ID", this.placeId)
    group.setAttribute("aria-label", label)
    group.querySelectorAll("form").forEach((form) => form.setAttribute("action", url))
    group.addEventListener("focusin", () => clearTimeout(this.placeTimer))
    group.addEventListener("focusout", (event) => {
      if (!group.contains(event.relatedTarget)) this.#startPlaceTimer()
    })
    row.append(group)
    if (!this.placeShown) {
      this.placeShown = true
      if (this.hasAnnouncerTarget) this.announcerTarget.textContent = label
      this.#startPlaceTimer()
    }
  }

  #startPlaceTimer() {
    clearTimeout(this.placeTimer)
    this.placeTimer = setTimeout(() => this.#withdrawPlace(), 8000)
  }

  // A form marked data-background-submit-sent and -saved (a quantity): -saved is the value the server has, -sent the
  // last one sent. Returns undefined when the value did not change, so that nothing is sent (Enter, then leaving the
  // field); otherwise the value, taken as sent. Null for the other forms.
  #changedValue(form) {
    if (!("backgroundSubmitSent" in form.dataset)) return null

    const value = form.querySelector("input[type=text]").value.trim()
    if (value === form.dataset.backgroundSubmitSent) return undefined

    form.dataset.backgroundSubmitSent = value
    return value
  }

  // A value that could not be saved: the field shows the server's again, unless something newer was typed since.
  #restoreSaved(form, value) {
    const saved = form.dataset.backgroundSubmitSaved
    const input = form.querySelector("input[type=text]")
    form.dataset.backgroundSubmitSent = saved
    if (input.value.trim() === value) input.value = saved
  }

  #rowOf(form) {
    return form.closest("li") ?? form
  }

  #withdrawPlace() {
    clearTimeout(this.placeTimer)
    this.#placeGroup()?.remove()
    this.placeId = null
    this.placeShown = false
  }

  #placeGroup() {
    return this.element.querySelector("[data-place]")
  }

  #csrfToken() {
    return document.querySelector("meta[name=csrf-token]")?.content ?? ""
  }

  render(html) {
    const page = new DOMParser().parseFromString(html, "text/html")
    const list = page.querySelector(`[data-controller~="${this.identifier}"]`)
    if (!list || !this.element.isConnected) return

    Turbo.morphChildren(this.element, list)
    // The attributes of this element are not morphed: what depends on them is applied again (store_filter).
    this.dispatch("rendered")
    this.#showChecks()
    this.#showPlace()
    const toasts = document.getElementById("toasts")
    const newToasts = page.getElementById("toasts")
    // A message of this refresh replaces those shown; none leaves them (the "Annuler" of a clearing).
    if (toasts && newToasts?.children.length) Turbo.morphChildren(toasts, newToasts)
  }
}
