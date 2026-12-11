import { Controller } from "@hotwired/stimulus"

// On a computer, a link that opens a day or what is late loads it in the dialog over the agenda (modal_controller.js)
// rather than as a page; a day of the week leads instead to its inline URL, the week with that day in a panel over
// it. On a phone browser it stays a page; a day of the month, shown under it there, has a dialog URL of its own. The
// Android app never has this controller (native modal). Decided on each
// click (before Turbo reads the link), so that a window resized meanwhile is followed.
export const WIDE = "(min-width: 768px)"

export default class extends Controller {
  static values = { inlineUrl: String, dialogUrl: String }

  // Again when the page is refreshed by a morph, which may have changed the link (a day seen from another month).
  connect() {
    this.pageUrl = this.element.getAttribute("href")
    this.pageAction = this.element.dataset.turboAction
  }

  // Kept in the cache of Turbo as it came: the window may have been resized when it is shown again.
  reset() {
    this.element.setAttribute("href", this.pageUrl)
    delete this.element.dataset.turboFrame
    if (this.pageAction) this.element.dataset.turboAction = this.pageAction
    else delete this.element.dataset.turboAction
  }

  route() {
    const wide = window.matchMedia(WIDE).matches
    const inline = wide && this.hasInlineUrlValue

    const dialogUrl = this.dialogUrlValue || this.pageUrl

    this.element.setAttribute("href", inline ? this.inlineUrlValue : wide ? dialogUrl : this.pageUrl)
    if (inline) {
      // Another day of the same week: replaced in the history, like the weeks themselves.
      this.element.dataset.turboAction = "replace"
    } else if (!wide && this.pageAction) {
      this.element.dataset.turboAction = this.pageAction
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
