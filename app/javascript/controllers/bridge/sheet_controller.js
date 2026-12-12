import { BridgeComponent } from "@hotwired/hotwire-native-bridge"

// The dialog over the page (shared/_modal.html.erb), in the Android app: while it is open, the back gesture of the
// phone closes it, as Escape does, rather than leaving the screen under it. In a browser, nothing.
//
//   <dialog data-controller="modal bridge--sheet"
//           data-action="modal:opened->bridge--sheet#opened close->bridge--sheet#closed">
export default class extends BridgeComponent {
  static component = "sheet"

  // The page left (a refresh): the app stops waiting for a back gesture.
  disconnect() {
    this.closed()
    super.disconnect()
  }

  opened() {
    if (!this.enabled) return

    this.send("opened", {}, () => this.element.dispatchEvent(new Event("cancel", { cancelable: true })))
  }

  closed() {
    if (this.enabled) this.send("closed")
  }
}
