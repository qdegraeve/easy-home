import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// The dialog over the page (shared/_modal.html.erb): it opens when its frame has loaded a day, what is late or a
// detail of a sheet, and closes on a click outside, on Escape, on its close button, or when an action in it leaves for
// the page (a "Fait", a task opened: the frame targets _top, the page behind is refreshed). An action that stays in it
// (accepting a proposal of an analysis) changes the page behind too: it is refreshed once the dialog is closed. It
// goes back the way it came, unless the device asks for less movement.
const CLOSING_TIMEOUT = 400
// The visit of a "refresh" stream comes after Turbo's debounce (150 ms); one Turbo skips (its own request) never comes.
const REFRESH_WINDOW = 1000
// turbo:before-visit too: in the Android app, a link to a screen of its own goes to the app without a turbo:visit.
const EVENTS_LEAVING = ["turbo:submit-start", "turbo:before-visit", "turbo:visit", "turbo:before-cache"]

export default class extends Controller {
  static targets = ["frame"]

  // Leaving for another page: closed at once, never kept open in the copy of the page Turbo caches. Not for a form
  // whose answer comes back in it (modal_stay_data), nor for the page refreshing itself (an analysis done, a member
  // elsewhere: a "refresh" stream, then a visit of the same address), which reloads the frame in place.
  connect() {
    this.dismiss = this.dismiss.bind(this)
    this.leaving = (event) => {
      if (this.staying(event)) return

      this.pageChanged = false // the page is left: no refresh of it to come after
      this.dismiss()
    }
    this.noteRefresh = (event) => {
      if (event.target.getAttribute?.("action") === "refresh") this.refreshAt = Date.now()
    }
    this.refreshed = () => { this.refreshAt = null }
    for (const name of EVENTS_LEAVING) {
      document.addEventListener(name, this.leaving)
    }
    document.addEventListener("turbo:before-stream-render", this.noteRefresh)
    document.addEventListener("turbo:load", this.refreshed)
  }

  disconnect() {
    for (const name of EVENTS_LEAVING) {
      document.removeEventListener(name, this.leaving)
    }
    document.removeEventListener("turbo:before-stream-render", this.noteRefresh)
    document.removeEventListener("turbo:load", this.refreshed)
  }

  staying(event) {
    if (event.type === "turbo:submit-start") return event.target.dataset?.turboFrame === this.frameTarget.id

    const refreshing = this.refreshAt && Date.now() - this.refreshAt < REFRESH_WINDOW
    return Boolean(refreshing && event.detail?.url === window.location.href)
  }

  // Something typed or chosen in a form of the dialog: kept as it is (data-turbo-permanent: neither reloaded nor
  // morphed) when the page refreshes meanwhile, until the form is sent or the dialog closed.
  editing(event) {
    if (event.target.form) this.frameTarget.setAttribute("data-turbo-permanent", "")
  }

  sent() {
    this.frameTarget.removeAttribute("data-turbo-permanent")
  }

  // Even while it was going down, or left open but not modal in a copy of the page: its frame is kept. What it loaded
  // replaces a form being filled (a link followed in it): refreshed with the page again.
  open() {
    this.sent()
    this.stopClosing?.()
    this.stopClosing = null
    this.element.classList.remove("closing")
    if (this.element.open && !modal(this.element)) this.element.removeAttribute("open")
    if (this.element.open) return // a form answered in it, its frame reloaded: already open

    this.element.showModal()
    this.dispatch("opened")
  }

  // A click on the backdrop lands on the dialog itself (its content, padding included, is inside).
  clickOutside(event) {
    if (event.target === this.element) this.close()
  }

  // A response without the frame (signed out, an error): shown as a page rather than nothing at all.
  missing(event) {
    event.preventDefault()
    event.detail.visit(event.detail.response)
  }

  // Escape: down the way it came too.
  cancel(event) {
    event.preventDefault()
    this.close()
  }

  close() {
    if (!this.element.open || this.element.classList.contains("closing")) return
    if (!window.matchMedia?.("(prefers-reduced-motion: no-preference)").matches) return this.dismiss()

    this.element.classList.add("closing")
    const ended = (event) => event.target === this.element && this.dismiss()
    this.element.addEventListener("animationend", ended)
    this.stopClosing = () => {
      clearTimeout(timeout)
      this.element.removeEventListener("animationend", ended)
    }
    const timeout = setTimeout(this.dismiss, CLOSING_TIMEOUT)
  }

  // Closed at once, where the closing was. Never permanent past it: a visit would carry what it shows to the next page
  // (its close event, which empties it, comes later).
  dismiss() {
    this.frameTarget.removeAttribute("data-turbo-permanent")
    this.stopClosing?.()
    this.stopClosing = null
    this.element.classList.remove("closing")
    if (this.element.open) this.element.close()
  }

  // A form sent in the dialog whose answer stays in it (modal_stay_data); the others leave for the page anyway.
  changed(event) {
    if (event.detail.success && event.target.dataset.turboFrame === this.frameTarget.id) this.pageChanged = true
  }

  // Emptied once closed: the next detail opened never shows the previous one first. The page behind, changed from
  // the dialog, is refreshed in place (a morph that keeps the scroll, where the page asks for it).
  clear() {
    this.frameTarget.removeAttribute("src")
    this.frameTarget.removeAttribute("data-turbo-permanent")
    this.frameTarget.innerHTML = ""
    if (!this.pageChanged) return

    this.pageChanged = false
    Turbo.visit(window.location.href, { action: "replace" })
  }
}

function modal(dialog) {
  try {
    return dialog.matches(":modal")
  } catch {
    return true // a browser that cannot tell
  }
}