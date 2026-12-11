import { Controller } from "@hotwired/stimulus"

// The stamp on the poster of a task done (TodayPosterComponent): it slams on the poster as soon as "C'est fait" is
// tapped, and the request waits a little, so that it is seen before the next poster takes its place.
export const STAMP_DURATION = 600
// After this, a poster that appears does not come from a stamp.
const NEXT_DELAY = 3000

let stampedAt = -NEXT_DELAY

export default class extends Controller {
  static targets = ["stamp"]

  // The poster that takes the place of the one done rises.
  connect() {
    if (Date.now() - stampedAt >= NEXT_DELAY) return

    this.element.classList.add("poster-next")
    // Once: the copy of the page that Turbo keeps would play it again.
    this.element.addEventListener("animationend", () => this.element.classList.remove("poster-next"), { once: true })
  }

  hold(event) {
    stampedAt = Date.now()
    this.stampTarget.hidden = false
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return

    event.preventDefault()
    setTimeout(() => event.detail.resume(), STAMP_DURATION)
  }

  // Not done after all (no network): the poster stays, without its stamp.
  settle(event) {
    if (event.detail.success) return

    stampedAt = -NEXT_DELAY
    this.stampTarget.hidden = true
  }
}
