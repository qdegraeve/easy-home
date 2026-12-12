import { Controller } from "@hotwired/stimulus"
import { canGoBack } from "../lib/way_back"

// The way back in the banner of a page, in a browser: back in the history when the page behind is one of the app
// (lib/way_back.js), as the back gesture does in the Android app (bridge--back, which acts first there); otherwise
// the link stays a link.
//
//   <a href="/plants" data-controller="bridge--back back" data-action="bridge--back#back back#back">…</a>
export default class extends Controller {
  back(event) {
    if (event.defaultPrevented || !canGoBack()) return

    event.preventDefault()
    window.history.back()
  }
}
