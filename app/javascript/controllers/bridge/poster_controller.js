import { BridgeComponent } from "@hotwired/hotwire-native-bridge"

// The movement of a page in the Android app, where each page is a screen of the phone (in a browser:
// lib/page_transitions.js): the poster tapped on the wall grows over the screen, in its ink, until its page is there;
// the way to the wall, in the banner of a section, folds the page back into its poster.
//
//   <div data-controller="bridge--poster" data-action="click->bridge--poster#open" data-page-section="plants">
//     …the page…
//   </div>
export default class extends BridgeComponent {
  static component = "poster"

  // With where each poster is, should the app be folding a page back into one.
  connect() {
    super.connect()
    const posters = [...this.posters].map((poster) => [poster.dataset.section, rect(poster)])
    this.send("shown", { posters: Object.fromEntries(posters) })
  }

  open(event) {
    if (!this.enabled || event.defaultPrevented) return

    const link = event.target.closest("a[href]")
    const poster = event.target.closest("[data-section]")
    if (poster && link?.parentElement === poster) {
      this.send("open", { ...rect(poster), color: inkOf(poster) })
    } else if (link?.getAttribute("href") === "/" && this.section && this.section !== "wall") {
      const banner = link.closest("header[data-ink]")
      if (banner) this.send("close", { section: this.section, color: inkOf(banner) })
    }
  }

  get posters() {
    return this.section === "wall" ? this.element.querySelectorAll("[data-section]") : []
  }

  get section() {
    return this.element.dataset.pageSection
  }
}

function rect(element) {
  const { left, top, width, height } = element.getBoundingClientRect()
  return { left, top, width, height }
}

// "rgb(53, 199, 129)" as the app reads it: "#35c781".
function inkOf(element) {
  const [red, green, blue] = getComputedStyle(element).backgroundColor.match(/\d+/g).map(Number)
  return `#${[red, green, blue].map((part) => part.toString(16).padStart(2, "0")).join("")}`
}
