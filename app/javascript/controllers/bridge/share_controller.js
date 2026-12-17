import { BridgeComponent } from "@hotwired/hotwire-native-bridge"

// "Partager" on the sheet of a recipe, in the Android app: its web view has no Web Share API (share_controller.js does
// it in a browser), so the app opens the share menu of Android with the text of the recipe. Only on the tap.
// The button is shown here: this controller only loads in the app.
//
//   <section data-controller="share bridge--share" data-bridge--share-title-value="Rougail">
//     <pre data-bridge--share-target="text">…</pre>
//     <button hidden data-bridge--share-target="shareButton" data-action="bridge--share#share">Partager</button>
//   </section>
export default class extends BridgeComponent {
  static component = "share"
  static targets = ["text", "shareButton"]
  static values = { title: String }

  connect() {
    super.connect()
    if (!navigator.share) this.shareButtonTargets.forEach((button) => { button.hidden = false })
  }

  share() {
    // Where the web view has Web Share, share_controller.js has already opened it.
    if (navigator.share) return

    // No check of `enabled`: on a cold load the app has not announced itself yet, and the bridge keeps the message
    // until it has (the component only loads in the app).
    this.send("share", { title: this.titleValue, text: this.textTarget.textContent })
  }
}
