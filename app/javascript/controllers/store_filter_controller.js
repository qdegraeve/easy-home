import { Controller } from "@hotwired/stimulus"

const COOKIE_MAX_AGE = 20 * 365 * 24 * 60 * 60 // as cookies.permanent

// The store chips of the shopping list (shopping_items/index.html.erb, docs/conception/liste-de-courses.md, § 2).
// A tap chooses the store in the page itself, without a request: only its column and "N'importe où" are shown, and
// the articles typed go there (the store of the form, its placeholder, the autocomplete). "Tout" shows every store.
//
// The choice is kept on the phone in the cookie the server reads (ShoppingItemsController::STORE_COOKIE): the page
// is rendered with it, so a refresh by morphing (a gesture, another member) or a later visit shows the same. The
// cookie is the truth: a refresh fetched before a tap comes back with the former chip, which is taken back at once,
// whether it morphs the whole page (selectedValueChanged) or only the list inside this element (reapply).
// The chips stay links (?store=3), for a phone without JavaScript.
export default class extends Controller {
  static targets = ["chip", "nav", "column", "addHere", "store", "field", "autocomplete", "empty", "emptyTitle"]
  static values = {
    selected: String,
    cookie: String,
    placeholder: String,
    placeholderStore: String,
    emptyTitle: String,
    emptyStoreTitle: String
  }

  connect() {
    // Chosen from the address (a link without JavaScript, a store just created): kept in the cookie by the server,
    // the address would choose it again at each refresh.
    const url = new URL(window.location.href)
    if (url.searchParams.has("store")) {
      url.searchParams.delete("store")
      window.history.replaceState(window.history.state, "", url)
    }
  }

  // Not ":prevent" in the action: a link opened in a new tab (a modifier key) stays a link.
  choose(event) {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey || event.button > 0) return

    event.preventDefault()
    const store = String(event.params.store)
    this.#keep(store)
    this.selectedValue = store
  }

  selectedValueChanged(selected) {
    const kept = this.#kept()
    if (kept !== null && selected !== kept) {
      this.selectedValue = kept
      return
    }
    this.#show(selected)
  }

  // The list morphed inside this element (background_submit_controller.js): its value is not, the chips and columns
  // are, as the server rendered them, perhaps from a former cookie.
  reapply() {
    const kept = this.#kept()
    if (kept !== null && kept !== this.selectedValue) this.selectedValue = kept
    else this.#show(this.selectedValue)
  }

  #show(selected) {
    const chip = selected && this.chipTargets.find((candidate) => candidate.dataset.storeId === selected)
    const store = chip ? chip.dataset.storeId : ""
    const name = chip ? chip.textContent.trim() : ""

    this.chipTargets.forEach((candidate) => {
      if (candidate.dataset.storeId === store) candidate.setAttribute("aria-current", "true")
      else candidate.removeAttribute("aria-current")
    })
    // A computer shows every store in a column: the chips only to go back to "Tout".
    if (this.hasNavTarget) this.navTarget.classList.toggle("lg:hidden", !store && this.chipTargets.length > 1)
    this.columnTargets.forEach((column) => {
      column.hidden = store !== "" && column.dataset.storeId !== "" && column.dataset.storeId !== store
    })
    this.addHereTargets.forEach((form) => { form.hidden = store !== "" })

    const placeholder = store ? this.placeholderStoreValue.replace("STORE", name) : this.placeholderValue
    if (this.hasStoreTarget) this.storeTarget.value = store
    if (this.hasFieldTarget) {
      this.fieldTarget.placeholder = placeholder
      this.fieldTarget.setAttribute("aria-label", placeholder)
    }
    if (this.hasAutocompleteTarget) {
      this.autocompleteTarget.setAttribute("data-shopping-autocomplete-selected-store-value", name)
    }

    if (this.hasEmptyTarget) {
      this.emptyTarget.hidden = this.columnTargets.some((column) => !column.hidden && Number(column.dataset.count) > 0)
    }
    if (this.hasEmptyTitleTarget) {
      this.emptyTitleTarget.textContent = store ? this.emptyStoreTitleValue.replace("STORE", name) : this.emptyTitleValue
    }
  }

  // The store kept on this phone, "" for "Tout"; null when the cookies cannot be read.
  #kept() {
    if (!this.cookieValue) return null

    const prefix = `${this.cookieValue}=`
    const cookie = document.cookie.split("; ").find((candidate) => candidate.startsWith(prefix))
    return cookie ? decodeURIComponent(cookie.slice(prefix.length)) : ""
  }

  #keep(store) {
    if (!this.cookieValue) return

    const secure = window.location.protocol === "https:" ? "; secure" : ""
    const maxAge = store ? COOKIE_MAX_AGE : 0
    document.cookie = `${this.cookieValue}=${encodeURIComponent(store)}; path=/; max-age=${maxAge}; samesite=lax${secure}`
  }
}
