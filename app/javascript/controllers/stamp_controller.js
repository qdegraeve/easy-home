import { Controller } from "@hotwired/stimulus"

// The stamp on the poster of a task done (TodayPosterComponent): it slams on the poster as soon as "C'est fait" is
// tapped, and the request waits a little, so that it is seen before the next poster takes its place.
export const STAMP_DURATION = 600

export default class extends Controller {
  static targets = ["stamp"]

  hold(event) {
    this.stampTarget.hidden = false
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return

    event.preventDefault()
    setTimeout(() => event.detail.resume(), STAMP_DURATION)
  }

  // Not done after all (no network): the poster stays, without its stamp.
  settle(event) {
    if (!event.detail.success) this.stampTarget.hidden = true
  }
}
