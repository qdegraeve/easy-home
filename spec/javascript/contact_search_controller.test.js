import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it } from "vitest"
import ContactSearchController from "../../app/javascript/controllers/contact_search_controller"

describe("search of the addresses", () => {
  let application

  const row = (id, text) => `
    <li><div id="${id}" data-contact-search-target="row" data-search-text="${text}"></div></li>`

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="contact-search">
        <input data-contact-search-target="input" data-action="input->contact-search#filter">
        <div id="health" data-contact-search-target="group"><ul>
          ${row("payet", "dr payet sante medecin generaliste 12 rue des lilas")}
          ${row("pharmacie", "pharmacie du centre sante")}
        </ul></div>
        <div id="restaurants" data-contact-search-target="group"><ul>
          ${row("lulu", "snack lulu restos ferme le lundi")}
        </ul></div>
        <p id="empty" data-contact-search-target="empty" hidden>Aucune adresse ne correspond.</p>
      </div>`
    application = Application.start()
    application.register("contact-search", ContactSearchController)
    await Promise.resolve()
  })

  afterEach(() => application.stop())

  const search = (text) => {
    const input = document.querySelector("input")
    input.value = text
    input.dispatchEvent(new Event("input"))
  }
  const shownRows = () => [...document.querySelectorAll("[data-contact-search-target=row]")]
    .filter((line) => !line.closest("li").hidden).map((line) => line.id)
  const shownGroups = () => [...document.querySelectorAll("[data-contact-search-target=group]")]
    .filter((group) => !group.hidden).map((group) => group.id)

  it("finds in the notes, ignoring accents and case, and hides the others", () => {
    search("  MÉDECIN ")

    expect(shownRows()).toEqual(["payet"])
  })

  it("matches the category and the address", () => {
    search("restos")
    expect(shownRows()).toEqual(["lulu"])

    search("rue des lilas")
    expect(shownRows()).toEqual(["payet"])
  })

  it("hides a group whose rows are all hidden, heading included", () => {
    search("santé")

    expect(shownRows()).toEqual(["payet", "pharmacie"])
    expect(shownGroups()).toEqual(["health"])
  })

  it("says when nothing matches", () => {
    search("tondeuse")

    expect(shownRows()).toEqual([])
    expect(shownGroups()).toEqual([])
    expect(document.querySelector("#empty").hidden).toBe(false)
  })

  it("shows everything again once the search is cleared", () => {
    search("tondeuse")
    search("")

    expect(shownRows()).toEqual(["payet", "pharmacie", "lulu"])
    expect(shownGroups()).toEqual(["health", "restaurants"])
    expect(document.querySelector("#empty").hidden).toBe(true)
  })
})
