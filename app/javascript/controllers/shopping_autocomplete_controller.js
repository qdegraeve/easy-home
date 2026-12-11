import { Controller } from "@hotwired/stimulus"
import { nameKey } from "../lib/shopping_name_key"
import { closeness, splitQuantity } from "../lib/shopping_search"

// The autocomplete of the shopping list: the articles the household has already typed, without a request per letter.
// The catalogue comes with the page (the `catalogue` target, JSON, refreshed with the list) and is searched here:
// from the 2nd letter, on the start of a word of the name (several words too: "creme fr"), accents, case and plural
// aside, then a letter off ("yahourt" proposes "Yaourt": only proposed, never merged), the most bought first, 5 at
// most. A quantity typed first ("3 lai", "500g de ri") is kept with the article chosen ("500 g Riz").
// Each proposal says where the article goes (the store chosen, else its own, else "N'importe où") or that it is
// already in the list. A proposal chosen (tap, or arrows then Enter) is sent like a name typed, at once.
// A combobox (WAI-ARIA): the field keeps the focus, the active proposal is its aria-activedescendant.
export default class extends Controller {
  static targets = ["field", "listbox", "catalogue"]
  static values = { selectedStore: String, anywhere: String, inList: String, units: Array }

  static MIN_LETTERS = 2
  static LIMIT = 5

  initialize() {
    this.proposals = []
    this.active = -1
    // A refresh of the list while proposals are shown must not close them under the finger.
    this.keepOpen = (event) => {
      const open = this.hasListboxTarget && !this.listboxTarget.hidden
      if (open && (event.target === this.listboxTarget || event.target === this.fieldTarget)) event.preventDefault()
    }
  }

  connect() {
    document.addEventListener("turbo:before-morph-element", this.keepOpen)
  }

  disconnect() {
    document.removeEventListener("turbo:before-morph-element", this.keepOpen)
  }

  search() {
    const { quantity, text } = splitQuantity(this.fieldTarget.value, this.unitsValue)
    const query = nameKey(text)
    this.quantity = quantity
    if (query.length < this.constructor.MIN_LETTERS) return this.close()

    const { products, inList } = JSON.parse(this.catalogueTarget.textContent)
    this.inList = new Set(inList)
    this.proposals = products
      .map((product) => ({ product, closeness: closeness(product.key, query) }))
      .filter(({ closeness }) => closeness !== null)
      .sort((a, b) => a.closeness - b.closeness || b.product.purchases - a.product.purchases ||
        a.product.name.localeCompare(b.product.name, "fr"))
      .slice(0, this.constructor.LIMIT)
      .map(({ product }) => product)
    this.active = -1
    this.#render()
  }

  navigate(event) {
    if (this.listboxTarget.hidden) return

    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      const step = event.key === "ArrowDown" ? 1 : -1
      this.active = (this.active + step + this.proposals.length) % this.proposals.length
      this.#highlight()
    } else if (event.key === "Enter" && this.active >= 0) {
      event.preventDefault()
      this.#choose(this.active)
    } else if (event.key === "Escape") {
      this.close()
    }
  }

  pick({ params: { index } }) {
    this.#choose(index)
  }

  // A tap on a proposal must not take the focus from the field: the keyboard stays open.
  keepFocus(event) {
    event.preventDefault()
  }

  close() {
    this.proposals = []
    this.active = -1
    this.listboxTarget.replaceChildren()
    this.listboxTarget.hidden = true
    this.fieldTarget.setAttribute("aria-expanded", "false")
    this.fieldTarget.removeAttribute("aria-activedescendant")
  }

  #choose(index) {
    const product = this.proposals[index]
    if (!product) return

    this.fieldTarget.value = this.quantity ? `${this.quantity} ${product.name}` : product.name
    this.close()
    this.fieldTarget.form.requestSubmit()
  }

  #render() {
    if (this.proposals.length === 0) return this.close()

    this.listboxTarget.replaceChildren(...this.proposals.map((product, index) => this.#option(product, index)))
    this.listboxTarget.hidden = false
    this.fieldTarget.setAttribute("aria-expanded", "true")
    this.#highlight()
  }

  #option(product, index) {
    const option = document.createElement("li")
    option.id = `${this.listboxTarget.id}-${index}`
    option.setAttribute("role", "option")
    option.dataset.action = "mousedown->shopping-autocomplete#keepFocus click->shopping-autocomplete#pick"
    option.dataset.shoppingAutocompleteIndexParam = index
    option.className = "flex min-h-12 cursor-pointer items-center justify-between gap-3 px-4 py-2 " +
      "hover:bg-subtle aria-selected:bg-ink aria-selected:text-paper"
    const name = document.createElement("span")
    name.className = "font-extrabold"
    name.textContent = product.name
    const where = document.createElement("span")
    where.className = "shrink-0 text-sm"
    where.textContent = this.#where(product)
    option.append(name, where)
    return option
  }

  #where(product) {
    if (this.inList.has(product.key)) return this.inListValue

    const store = this.selectedStoreValue || product.store || this.anywhereValue
    return [store, product.aisle].filter(Boolean).join(" · ")
  }

  #highlight() {
    this.listboxTarget.querySelectorAll("[role=option]").forEach((option, index) => {
      option.setAttribute("aria-selected", String(index === this.active))
    })
    if (this.active >= 0) {
      this.fieldTarget.setAttribute("aria-activedescendant", `${this.listboxTarget.id}-${this.active}`)
    } else {
      this.fieldTarget.removeAttribute("aria-activedescendant")
    }
  }
}
