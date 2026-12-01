import { Controller } from "@hotwired/stimulus"

// On a computer, a link that opens a day or what is late loads it in the dialog over the agenda (modal_controller.js)
// rather than as a page. On a phone browser it stays a page; the Android app never has this controller (native modal).
// Decided on each click (before Turbo reads the link), so that a window resized meanwhile is followed.
export const WIDE = "(min-width: 768px)"

export default class extends Controller {
  route() {
    if (window.matchMedia(WIDE).matches) {
      this.element.dataset.turboFrame = "modal"
    } else {
      delete this.element.dataset.turboFrame
    }
  }
}