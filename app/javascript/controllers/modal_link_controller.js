import { Controller } from "@hotwired/stimulus"

// On a computer, a link that opens a day or what is late loads it in the dialog over the agenda (modal_controller.js)
// rather than as a page; a day of the week leads instead to its inline URL, the week with that day in a panel over
// it. On a phone browser it stays a page; the Android app never has this controller (native modal). Decided on each
// click (before Turbo reads the link), so that a window resized meanwhile is followed.
export const WIDE = "(min-width: 768px)"

export default class extends Controller {
  static values = { inlineUrl: String }

  connect() {
    this.pageUrl = this.element.getAttribute("href")
  }

  route() {
    const wide = window.matchMedia(WIDE).matches
    const inline = wide && this.hasInlineUrlValue

    this.element.setAttribute("href", inline ? this.inlineUrlValue : this.pageUrl)
    if (inline) {
      // Another day of the same week: replaced in the history, like the weeks themselves.
      this.element.dataset.turboAction = "replace"
    } else {
      delete this.element.dataset.turboAction
    }
    if (wide && !inline) {
      this.element.dataset.turboFrame = "modal"
    } else {
      delete this.element.dataset.turboFrame
    }
  }
}
