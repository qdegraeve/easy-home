import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import Sortable from "sortablejs"

// Drags a plant of the list of plants to another location (ADR 0032). On the element around the locations: each
// `list` target is the list of a location (data-location-id, empty for "Sans emplacement"), each plant row holds the
// address that moves it (data-plant-move-url).
//
// With a mouse, the row follows at once (a few pixels first, so that a click still opens the plant); with a finger,
// after a long press, so that the page still scrolls. Sortable's own fallback is used everywhere instead of the
// browser's drag and drop, which a finger does not start in the Android app.
//
// Dropped in another location, the plant is sent as a form: Turbo follows the redirect to the list, morphed with the
// scroll kept (turbo_refreshes_with), which brings the counts and the "Analyse à revoir" of the server. Within its own
// location, nothing moves: the plants stay sorted by name.
export default class extends Controller {
  static targets = ["list"]

  initialize() {
    this.sortables = new Map()
  }

  // A page left during a drag gives the refresh back.
  disconnect() {
    document.documentElement.classList.remove("overscroll-y-contain")
  }

  // The release of a drag ends with a click on the link of the row: it would open the plant (click action, in the
  // capture phase).
  ignoreClickAfterDrag(event) {
    if (!this.dragged) return

    event.preventDefault()
    event.stopPropagation()
  }

  // A long press on a link would open the menu of the link instead of dragging it (contextmenu action).
  preventTouchMenu(event) {
    if (event.pointerType === "touch") event.preventDefault()
  }

  listTargetConnected(list) {
    const sortable = Sortable.create(list, {
      group: "plants",
      sort: false,
      // The plants only: a location without one is taken as empty, the plant goes into it wherever it is dropped.
      draggable: "li:has([data-plant-move-url])",
      forceFallback: true,
      fallbackTolerance: 5,
      delay: 300,
      delayOnTouchOnly: true,
      ghostClass: "opacity-40",
      chosenClass: "bg-subtle",
      onStart: () => this.#startDrag(),
      onEnd: (event) => this.#move(event)
    })
    this.sortables.set(list, sortable)
  }

  listTargetDisconnected(list) {
    this.sortables.get(list)?.destroy()
    this.sortables.delete(list)
  }

  // In a phone's browser, a drag down at the top of the page would pull it to refresh it.
  #startDrag() {
    this.dragged = true
    document.documentElement.classList.add("overscroll-y-contain")
  }

  #move({ item, from, to }) {
    document.documentElement.classList.remove("overscroll-y-contain")
    setTimeout(() => (this.dragged = false))
    if (from === to) return

    this.#submit(item.querySelector("[data-plant-move-url]").dataset.plantMoveUrl, to.dataset.locationId)
  }

  #submit(url, locationId) {
    const form = document.createElement("form")
    form.method = "post"
    form.action = url
    form.hidden = true
    const fields = { _method: "patch", location_id: locationId, authenticity_token: this.#csrfToken() }
    Object.entries(fields).forEach(([name, value]) => {
      const input = document.createElement("input")
      input.type = "hidden"
      input.name = name
      input.value = value
      form.append(input)
    })
    // Refused or not sent (no network): the list is fetched again, the plant back where the server has it.
    form.addEventListener("turbo:submit-end", ({ detail }) => {
      if (!detail.success) Turbo.visit(window.location.href, { action: "replace" })
    })
    document.body.append(form)
    form.requestSubmit()
    form.remove()
  }

  #csrfToken() {
    return document.querySelector("meta[name=csrf-token]")?.content ?? ""
  }
}
