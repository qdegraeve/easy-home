import { Controller } from "@hotwired/stimulus"

// The dialog over the page (shared/_modal.html.erb): it opens when its frame has loaded a day or what is late, and
// closes on a click outside, on Escape, on its close button, or when an action in it leaves for the page (a "Fait", a
// task opened: the frame targets _top, the agenda behind is refreshed). It goes back down the way it came, unless the
// device asks for less movement.
const CLOSING_TIMEOUT = 400
export default class extends Controller {
  static targets = ["frame"]

  connect() {
    this.close = this.close.bind(this)
    document.addEventListener("turbo:submit-start", this.close)
    document.addEventListener("turbo:visit", this.close)
  }

  disconnect() {
    document.removeEventListener("turbo:submit-start", this.close)
    document.removeEventListener("turbo:visit", this.close)
  }

  open() {
    if (!this.element.open) this.element.showModal()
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
    if (!window.matchMedia?.("(prefers-reduced-motion: no-preference)").matches) return this.element.close()

    this.element.classList.add("closing")
    const closed = () => {
      clearTimeout(timeout)
      this.element.classList.remove("closing")
      if (this.element.open) this.element.close()
    }
    const timeout = setTimeout(closed, CLOSING_TIMEOUT)
    this.element.addEventListener("animationend", closed, { once: true })
  }

  // Emptied once closed: the next day opened never shows the previous one first.
  clear() {
    this.frameTarget.removeAttribute("src")
    this.frameTarget.innerHTML = ""
  }
}