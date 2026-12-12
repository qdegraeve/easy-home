import { Controller } from "@hotwired/stimulus"
import { canGoBack } from "../lib/way_back"

// The way back in the banner of a page, in a browser: back in the history when the page behind is one of the app
// (lib/way_back.js), as the back gesture does in the Android app (bridge--back, which acts first there and stops this
// one); otherwise, or opened elsewhere (a new tab, a modifier key), the link stays a link.
//
//   <a href="/plants" data-controller="bridge--back back" data-action="bridge--back#back back#back">…</a>
export default class extends Controller {
  back(event) {
    const elsewhere = event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey
    if (event.defaultPrevented || elsewhere || !canGoBack()) return

    event.preventDefault()
    window.history.back()
  }
}
