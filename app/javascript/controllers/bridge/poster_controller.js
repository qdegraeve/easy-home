import { BridgeComponent } from "@hotwired/hotwire-native-bridge"

// The movement of a page in the Android app, where each page is a screen of the phone (in a browser:
// lib/page_transitions.js): the poster tapped on the wall grows over the screen, in its ink, until its page is there.
//
//   <div data-controller="bridge--poster" data-action="click->bridge--poster#open">…the page…</div>
export default class extends BridgeComponent {
  static component = "poster"

  connect() {
    super.connect()
    this.send("shown")
  }

  open(event) {
    const poster = event.target.closest("[data-section]")
    if (!this.enabled || event.defaultPrevented || !poster || event.target.closest("a")?.parentElement !== poster) return

    const { left, top, width, height } = poster.getBoundingClientRect()
    const color = getComputedStyle(poster).backgroundColor
    this.send("open", { left, top, width, height, color: hex(color) })
  }
}

// "rgb(53, 199, 129)" as the app reads it: "#35c781".
function hex(color) {
  const [red, green, blue] = color.match(/\d+/g).map(Number)
  return `#${[red, green, blue].map((part) => part.toString(16).padStart(2, "0")).join("")}`
}
