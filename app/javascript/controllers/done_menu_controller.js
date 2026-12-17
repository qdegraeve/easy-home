import { Controller } from "@hotwired/stimulus"

// The menu of "Fait" (DoneMenuComponent), a native popover: "Un autre jour…" opens the dialog over the page, and a
// click in a popover does not close it. Closed at once, rather than found open again when the dialog is.
export default class extends Controller {
  hide() {
    if (this.element.matches(":popover-open")) this.element.hidePopover()
  }
}
