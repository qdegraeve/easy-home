import { Controller } from "@hotwired/stimulus"

// Keeps the screen on while a page is open (the cooking mode, docs/conception/cuisine.md, § 6), with the Screen Wake
// Lock API of the browser, and shows its pill ("Écran allumé") only while it holds the lock. Asked when the page opens
// and again when it comes back to the foreground (the browser releases the lock when the page is hidden); released when
// the page is left.
//
// A browser without the API does nothing; one that refuses (battery saver) says "wake-lock:refused". In the Android
// app, bridge/awake_controller.js takes over in both cases.
//
//   <header data-controller="wake-lock">
//     <span hidden data-wake-lock-target="pill">Écran allumé</span>
//   </header>
export default class extends Controller {
  static targets = ["pill"]

  sentinel = null
  asking = false
  connected = false

  connect() {
    this.connected = true
    this.visibility = () => { if (document.visibilityState === "visible") this.acquire() }
    document.addEventListener("visibilitychange", this.visibility)
    this.acquire()
  }

  disconnect() {
    this.connected = false
    document.removeEventListener("visibilitychange", this.visibility)
    Promise.resolve(this.sentinel?.release()).catch(() => {})
    this.sentinel = null
  }

  async acquire() {
    if (!navigator.wakeLock || this.sentinel || this.asking) return

    this.asking = true
    try {
      const sentinel = await navigator.wakeLock.request("screen")

      // The page was left while the browser was answering: nobody is left to need the lock.
      if (!this.connected) return Promise.resolve(sentinel.release()).catch(() => {})

      this.sentinel = sentinel
      this.sentinel.addEventListener("release", () => this.lost())
      this.show(true)
    } catch {
      this.dispatch("refused")
    } finally {
      this.asking = false
    }
  }

  // The browser took the lock back (the page was hidden): it is asked again when the page is seen.
  lost() {
    this.sentinel = null
    this.show(false)
  }

  show(held) {
    this.pillTargets.forEach((pill) => { pill.hidden = !held })
  }
}
