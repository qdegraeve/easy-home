import { Controller } from "@hotwired/stimulus"

// The basket of the shopping list on a phone (shopping_items/index.html.erb): hidden in a dialog, opened from its
// button whose number grows at each check, as the basket of a shop. Checking never sends the page down to the basket
// any more. On a computer the same dialog is shown in the page (CSS) and the button hidden.
//
// It closes on a click outside, on Escape (native) and on its close button. The list is refreshed by morphing
// (background_submit_controller.js, a member checking elsewhere): the dialog stays open meanwhile. The number follows
// the checks at once, before the server, network or not (background-submit:counted); the button bounces when it
// grows. An article checked without network stays in its store until it is sent: the dialog shows it then.
export default class extends Controller {
  static targets = ["button", "number", "dialog"]
  static values = { count: Number, labelOne: String, labelOther: String }

  connect() {
    this.keepOpen = (event) => {
      if (!this.hasDialogTarget || event.target !== this.dialogTarget) return
      if (event.detail.attributeName === "open") event.preventDefault()
    }
    document.addEventListener("turbo:before-morph-attribute", this.keepOpen)
    // Closed before Turbo keeps the page for "back": restored with its open attribute, it would come back without
    // its modal state (no backdrop, no Escape).
    this.closeBeforeCache = () => this.close()
    document.addEventListener("turbo:before-cache", this.closeBeforeCache)
    // On a computer the basket is in the page: a dialog opened on a narrow window would stay modal once widened.
    this.wide = window.matchMedia?.("(min-width: 64rem)")
    this.wide?.addEventListener("change", this.closeBeforeCache)
    // Stimulus calls countValueChanged before connect with the number of the page: no bounce on loading.
    this.shown = true
  }

  disconnect() {
    this.shown = false
    document.removeEventListener("turbo:before-morph-attribute", this.keepOpen)
    document.removeEventListener("turbo:before-cache", this.closeBeforeCache)
    this.wide?.removeEventListener("change", this.closeBeforeCache)
  }

  open() {
    if (this.hasDialogTarget && !this.dialogTarget.open) this.dialogTarget.showModal()
  }

  close() {
    if (this.hasDialogTarget && this.dialogTarget.open) this.dialogTarget.close()
  }

  // A click on the backdrop lands on the dialog itself (its content, padding included, is inside).
  closeOutside(event) {
    if (event.target === this.dialogTarget) this.close()
  }

  // The cross of an article: its toast ("Annuler") shows under the dialog, so the dialog makes way for it.
  closeOnRemove(event) {
    if ("backgroundSubmitRemove" in event.target.dataset) this.close()
  }

  // The number of the page, counted by background_submit_controller.js: shown even when the value is the same, since
  // a refresh of the list puts the server's number back first.
  count({ detail: { count } }) {
    this.countValue = count
    this.#showCount()
  }

  countValueChanged(count, previous) {
    this.#showCount()
    if (!this.shown || count <= previous || !this.hasButtonTarget) return
    if (window.matchMedia?.("(prefers-reduced-motion: reduce)").matches) return

    this.buttonTarget.animate?.(
      [{ transform: "scale(1)" }, { transform: "scale(1.15)" }, { transform: "scale(1)" }],
      { duration: 300, easing: "ease-out" }
    )
  }

  #showCount() {
    this.numberTargets.forEach((number) => { number.textContent = this.countValue })
    // Emptied (cleared, the last one unchecked): nothing left to show, and its toast ("Annuler") must be in reach.
    if (this.countValue === 0) this.close()
    if (!this.hasButtonTarget) return

    this.buttonTarget.hidden = this.countValue === 0
    const label = this.countValue <= 1 ? this.labelOneValue : this.labelOtherValue
    if (label) this.buttonTarget.setAttribute("aria-label", label.replace("COUNT", this.countValue))
  }
}
