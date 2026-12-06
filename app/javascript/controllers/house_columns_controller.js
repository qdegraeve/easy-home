import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Maison in columns on a computer (HouseColumnsComponent). Says how the page moves for the View Transition that Turbo
// starts (html[data-house-move], read by application.tailwind.css), and leads one level up on Escape.
//
// The move compares the page shown with the one coming: deeper is "forward", higher is "back", two levels at once
// "jump", another item at the same level "same"; the same page again (a refresh after "Fait") does not move.
export function houseMove(from, to) {
  if (!to || from.key === to.key) return "none"

  const step = to.depth - from.depth
  if (Math.abs(step) > 1) return "jump"
  if (step > 0) return "forward"
  if (step < 0) return "back"
  return "same"
}

export default class extends Controller {
  static values = { depth: Number, key: String, upUrl: String }

  // turbo:before-render runs inside the transition, before the new page is drawn: in time for its animations.
  prepare(event) {
    const next = event.detail.newBody.querySelector("[data-controller~='house-columns']")
    const to = next && {
      depth: Number(next.dataset.houseColumnsDepthValue),
      key: next.dataset.houseColumnsKeyValue
    }
    document.documentElement.dataset.houseMove = houseMove({ depth: this.depthValue, key: this.keyValue }, to)
  }

  // Escape leads one level up, unless it closes something else (a dialog) or is typed in a field.
  up(event) {
    if (!this.upUrlValue || event.defaultPrevented) return
    if (document.querySelector("dialog[open]")) return
    if (event.target instanceof Element && event.target.closest("input, textarea, select, [contenteditable]")) return

    Turbo.visit(this.upUrlValue)
  }
}
