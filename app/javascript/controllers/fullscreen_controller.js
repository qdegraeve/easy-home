import { Controller } from "@hotwired/stimulus"

// "Plein écran" (the cooking mode): the page takes the whole screen of a browser, the Fullscreen API, on a tap of the
// user (a browser refuses it otherwise). The button is there only where the browser offers it (not on an iPhone's
// Safari); the page leaves the Android app out. Its label follows the state, which the user can also change with Escape.
//
//   <button hidden data-controller="fullscreen" data-action="fullscreen#toggle" data-fullscreen-enter-value="Plein écran"
//           data-fullscreen-exit-value="Quitter le plein écran">Plein écran</button>
export default class extends Controller {
  static values = { enter: String, exit: String }

  connect() {
    if (!document.fullscreenEnabled) return

    this.changed = () => this.update()
    document.addEventListener("fullscreenchange", this.changed)
    this.element.hidden = false
    this.update()
  }

  disconnect() {
    document.removeEventListener("fullscreenchange", this.changed)
    if (document.fullscreenElement) document.exitFullscreen().catch(() => {})
  }

  toggle() {
    const request = document.fullscreenElement ?
      document.exitFullscreen() :
      document.documentElement.requestFullscreen()

    request.catch(() => {})
  }

  update() {
    const active = Boolean(document.fullscreenElement)

    this.element.textContent = active ? this.exitValue : this.enterValue
    this.element.setAttribute("aria-pressed", String(active))
  }
}
