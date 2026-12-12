import { Controller } from "@hotwired/stimulus"

// The dialog over the page (shared/_modal.html.erb): it opens when its frame has loaded a day or what is late, and
// closes on a click outside, on Escape, on its close button, or when an action in it leaves for the page (a "Fait", a
// task opened: the frame targets _top, the agenda behind is refreshed). It goes back down the way it came, unless the
// device asks for less movement.
const CLOSING_TIMEOUT = 400
// turbo:before-visit too: in the Android app, a link to a screen of its own goes to the app without a turbo:visit.
const EVENTS_LEAVING = ["turbo:submit-start", "turbo:before-visit", "turbo:visit", "turbo:before-cache"]

export default class extends Controller {
  static targets = ["frame"]

  // Leaving for another page: closed at once, never kept open in the copy of the page Turbo caches.
  connect() {
    this.dismiss = this.dismiss.bind(this)
    for (const name of EVENTS_LEAVING) {
      document.addEventListener(name, this.dismiss)
    }
  }

  disconnect() {
    for (const name of EVENTS_LEAVING) {
      document.removeEventListener(name, this.dismiss)
    }
  }

  // Even while it was going down, or left open but not modal in a copy of the page: its frame is kept.
  open() {
    this.stopClosing?.()
    this.stopClosing = null
    this.element.classList.remove("closing")
    if (this.element.open && !modal(this.element)) this.element.removeAttribute("open")
    if (!this.element.open) this.element.showModal()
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

  // Closed at once, where the closing was.
  dismiss() {
    this.stopClosing?.()
    this.stopClosing = null
    this.element.classList.remove("closing")
    if (this.element.open) this.element.close()
  }

  // Emptied once closed: the next day opened never shows the previous one first.
  clear() {
    this.frameTarget.removeAttribute("src")
    this.frameTarget.innerHTML = ""
  }
}

function modal(dialog) {
  try {
    return dialog.matches(":modal")
  } catch {
    return true // a browser that cannot tell
  }
}