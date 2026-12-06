import { Application } from "@hotwired/stimulus"
import { readFileSync } from "node:fs"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import ShoppingAutocompleteController from "../../app/javascript/controllers/shopping_autocomplete_controller"
import { nameKey } from "../../app/javascript/lib/shopping_name_key"

const product = (name, purchases, store = null, aisle = null) => ({ name, key: nameKey(name), store, aisle, purchases })
const CATALOGUE = {
  products: [
    product("Lardons", 9, "Leclerc", "Frais"),
    product("Pâtes au lard", 1),
    product("Lait", 42, "Leclerc", "Frais"),
    product("Œufs", 30, "Leclerc", "Frais"),
    product("Dentifrice", 6, "Pharmacie", "Hygiène"),
    product("Yaourts nature", 3, "Leclerc", "Frais")
  ],
  inList: [nameKey("Lait")]
}

describe("the key of an article name", () => {
  it("is the one Ruby gives, on the shared examples", () => {
    const examples = JSON.parse(readFileSync("spec/fixtures/files/shopping_name_keys.json", "utf8"))

    expect(examples.map(([name]) => nameKey(name))).toEqual(examples.map(([, key]) => key))
  })
})

describe("the autocomplete of the shopping list", () => {
  let application, submitted

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="shopping-autocomplete" data-shopping-autocomplete-selected-store-value=""
           data-shopping-autocomplete-anywhere-value="N'importe où"
           data-shopping-autocomplete-in-list-value="déjà dans la liste"
           data-shopping-autocomplete-units-value='["g", "kg", "l", "paquets"]'>
        <script type="application/json" data-shopping-autocomplete-target="catalogue">
          ${JSON.stringify(CATALOGUE)}
        </script>
        <form>
          <input data-shopping-autocomplete-target="field" role="combobox" aria-expanded="false"
                 data-action="input->shopping-autocomplete#search keydown->shopping-autocomplete#navigate">
        </form>
        <ul id="proposals" role="listbox" hidden data-shopping-autocomplete-target="listbox"></ul>
      </div>`
    submitted = []
    HTMLFormElement.prototype.requestSubmit = vi.fn(function () { submitted.push(this.querySelector("input").value) })
    application = Application.start()
    application.register("shopping-autocomplete", ShoppingAutocompleteController)
    await Promise.resolve()
  })

  afterEach(async () => {
    document.body.innerHTML = ""
    await new Promise((resolve) => setTimeout(resolve, 0))
    application.stop()
  })

  const field = () => document.querySelector("input")
  const options = () => [...document.querySelectorAll("[role=option]")].map((option) => option.textContent)
  const type = (text) => {
    field().value = text
    field().dispatchEvent(new Event("input"))
  }
  const press = (key) => field().dispatchEvent(new KeyboardEvent("keydown", { key, cancelable: true }))

  it("proposes from the 2nd letter, on the start of a word, accents aside, the most bought first", () => {
    type("l")
    expect(document.querySelector("[role=listbox]").hidden).toBe(true)

    type("LA")
    expect(options()).toEqual([
      "Laitdéjà dans la liste", "LardonsLeclerc · Frais", "Pâtes au lardN'importe où"
    ])
    expect(field().getAttribute("aria-expanded")).toBe("true")

    type("oe")
    expect(options()).toEqual(["ŒufsLeclerc · Frais"])
    type("zz")
    expect(document.querySelector("[role=listbox]").hidden).toBe(true)
  })

  it("searches several words, and keeps a count typed first with the article chosen", () => {
    type("pates au")
    expect(options()).toEqual(["Pâtes au lardN'importe où"])
    type("3 lar")
    expect(options()).toEqual(["LardonsLeclerc · Frais", "Pâtes au lardN'importe où"])

    press("ArrowDown")
    press("Enter")
    expect(submitted).toEqual(["3 Lardons"])
  })

  it("proposes after the exact matches an article a letter off, and keeps an amount typed first", () => {
    type("yahourt")
    expect(options()).toEqual(["Yaourts natureLeclerc · Frais"])

    type("500g de lar")
    expect(options()).toEqual(["LardonsLeclerc · Frais", "Pâtes au lardN'importe où"])
    press("ArrowDown")
    press("Enter")
    expect(submitted).toEqual(["500 g Lardons"])
  })

  it("says the store chosen with its chip, where the article will go", () => {
    document.querySelector("[data-controller]").dataset.shoppingAutocompleteSelectedStoreValue = "Pharmacie"
    type("oe")

    expect(options()).toEqual(["ŒufsPharmacie · Frais"])
  })

  it("chooses with the arrows and Enter, then sends the name at once, the list closed", () => {
    type("la")
    press("ArrowDown")
    press("ArrowDown")
    expect(field().getAttribute("aria-activedescendant")).toBe("proposals-1")
    expect(document.getElementById("proposals-1").getAttribute("aria-selected")).toBe("true")

    press("Enter")
    expect(submitted).toEqual(["Lardons"])
    expect(document.querySelector("[role=listbox]").hidden).toBe(true)
  })

  it("chooses with a tap, keeping the focus in the field", async () => {
    type("den")
    await Promise.resolve() // the actions of a proposal are bound once Stimulus sees it
    const option = document.querySelector("[role=option]")
    const mousedown = new MouseEvent("mousedown", { bubbles: true, cancelable: true })
    option.dispatchEvent(mousedown)
    option.click()

    expect(mousedown.defaultPrevented).toBe(true)
    expect(submitted).toEqual(["Dentifrice"])
  })

  it("keeps the proposals open through a refresh of the list", () => {
    type("la")
    const event = new CustomEvent("turbo:before-morph-element", { bubbles: true, cancelable: true })
    document.querySelector("[role=listbox]").dispatchEvent(event)

    expect(event.defaultPrevented).toBe(true)
  })
})
