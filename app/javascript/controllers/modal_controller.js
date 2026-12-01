import { Controller } from "@hotwired/stimulus"

// The dialog over the agenda on a computer (shared/_modal.html.erb): it opens when its frame has loaded a day or what
// is late, and closes on a click outside, on Escape (native), on its close button, or when an action in it leaves
// for the page (a "Fait", a task opened: the frame targets _top, the agenda behind is refreshed).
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

  close() {
    if (this.element.open) this.element.close()
  }

  // Emptied once closed: the next day opened never shows the previous one first.
  clear() {
    this.frameTarget.removeAttribute("src")
    this.frameTarget.innerHTML = ""
  }
}