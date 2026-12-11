import { BridgeComponent } from "@hotwired/hotwire-native-bridge"

// The way back in the banner of a page, in the Android app: it does what the back gesture of the phone does (closing a
// modal, coming back to the list where it was), rather than opening the page above as a new screen. In a browser, the
// link stays a link.
//
//   <a href="/plants" data-controller="bridge--back" data-action="bridge--back#back">…</a>
export default class extends BridgeComponent {
  static component = "back"

  back(event) {
    if (!this.enabled) return

    event.preventDefault()
    const { pathname, search } = new URL(this.element.href)
    this.send("back", { path: pathname + search })
  }
}