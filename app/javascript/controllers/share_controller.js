import { Controller } from "@hotwired/stimulus"

// "Partager" on the sheet of a recipe (docs/conception/cuisine.md, § 8): the plain text of the recipe is in the page,
// and leaves only on a tap.
//
// - "Partager" opens the share menu of the browser (Web Share API) and is shown only where it exists; in the Android
//   app, whose web view lacks it, bridge/share_controller.js shows it and opens the share menu of Android;
// - "Copier le texte" works everywhere (Clipboard API, else the selection of the text), and says "Texte copié".
//
// Someone who closes the share menu is not an error: nothing is said.
//
//   <section data-controller="share" data-share-title-value="Rougail" data-share-copied-value="Texte copié"
//            data-share-copy-failed-value="Copie impossible">
//     <pre data-share-target="text">…</pre>
//     <button hidden data-share-target="shareButton" data-action="share#share">Partager</button>
//     <button data-action="share#copy">Copier le texte</button>
//     <p hidden role="status" data-share-target="status"></p>
//   </section>
export default class extends Controller {
  static targets = ["text", "shareButton", "status"]
  static values = { title: String, copied: String, copyFailed: String }

  connect() {
    if (navigator.share) this.shareButtonTargets.forEach((button) => { button.hidden = false })
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  async share() {
    if (!navigator.share) return

    try {
      await navigator.share({ title: this.titleValue, text: this.textTarget.textContent })
    } catch {
      // Closed by the person (AbortError) or refused by the browser: "Copier le texte" is still there.
    }
  }

  async copy() {
    const text = this.textTarget.textContent
    try {
      await navigator.clipboard.writeText(text)
      this.say(this.copiedValue)
    } catch {
      this.say(this.copySelection() ? this.copiedValue : this.copyFailedValue)
    }
  }

  // Without the Clipboard API (an old browser, a page not in https): the text is selected, which also lets the person
  // copy it by hand if the browser refuses.
  copySelection() {
    const range = document.createRange()
    range.selectNodeContents(this.textTarget)
    const selection = window.getSelection()
    selection.removeAllRanges()
    selection.addRange(range)
    try {
      return document.execCommand("copy")
    } catch {
      return false
    }
  }

  say(message) {
    this.statusTarget.textContent = message
    this.statusTarget.hidden = false
    clearTimeout(this.timer)
    this.timer = setTimeout(() => { this.statusTarget.hidden = true }, 4000)
  }
}
