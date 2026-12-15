import { BridgeComponent } from "@hotwired/hotwire-native-bridge"

// Keeps the screen on in the Android app when the web view cannot (wake_lock_controller.js, which does it in a
// browser): without the Screen Wake Lock API, or when it refuses ("wake-lock:refused"). The app keeps the screen on
// while the page is open; the pill is shown once it says it does.
//
//   <header data-controller="wake-lock bridge--awake" data-action="wake-lock:refused->bridge--awake#keepOn">
//     <span hidden data-wake-lock-target="pill" data-bridge--awake-target="pill">Écran allumé</span>
//   </header>
export default class extends BridgeComponent {
  static component = "awake"
  static targets = ["pill"]

  keeping = false

  connect() {
    super.connect()
    if (!navigator.wakeLock) this.keepOn()
  }

  disconnect() {
    if (this.keeping) this.send("release")
    this.keeping = false
    super.disconnect()
  }

  keepOn() {
    if (!this.enabled || this.keeping) return

    this.keeping = true
    this.send("keepOn", {}, () => {
      this.pillTargets.forEach((pill) => { pill.hidden = false })
    })
  }
}
