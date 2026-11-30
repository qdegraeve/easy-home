import { Controller } from "@hotwired/stimulus"

// Refreshes the preview of the next dates of the task form (a Turbo Frame) when the rhythm changes: only the rhythm
// fields are sent, the server computes the dates (RhythmPreviewsController). Typing in the interval waits a little,
// so that "12" sends one request, not two.
export const RHYTHM_FIELDS = /^task\[(recurrence_type|due_on|interval|unit|weekdays)\]/

export function previewQuery(form) {
  const query = new URLSearchParams()
  for (const [name, value] of new FormData(form)) {
    if (RHYTHM_FIELDS.test(name)) query.append(name, value)
  }
  return query.toString()
}

export default class extends Controller {
  static targets = ["frame"]
  static values = { url: String, delay: { type: Number, default: 300 } }

  disconnect() {
    clearTimeout(this.timer)
  }

  update(event) {
    if (event?.target?.name && !RHYTHM_FIELDS.test(event.target.name)) return

    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.load(), event?.type === "input" ? this.delayValue : 0)
  }

  load() {
    this.frameTarget.src = `${this.urlValue}?${previewQuery(this.element)}`
  }
}
