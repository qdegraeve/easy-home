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

describe("household filter of the addresses", () => {
  let application

  const row = (id, household, text) => `
    <li><div id="${id}" data-contact-search-target="row" data-household="${household}" data-search-text="${text}">
    </div></li>`
  const select = `
    <select data-contact-search-target="household" data-action="contact-search#filter">
      <option value="">Tous les foyers</option>
      <option value="1">La Case</option>
      <option value="2">Le Gîte</option>
    </select>`

  const render = (withSelect) => {
    document.body.innerHTML = `
      <div data-controller="contact-search">
        <input data-contact-search-target="input" data-action="input->contact-search#filter">
        ${withSelect ? select : ""}
        <div id="health" data-contact-search-target="group"><ul>
          ${row("payet", 1, "dr payet sante")}
          ${row("pharmacie", 2, "pharmacie du centre sante")}
        </ul></div>
        <div id="restaurants" data-contact-search-target="group"><ul>
          ${row("lulu", 2, "snack lulu restos")}
        </ul></div>
        <p id="empty" data-contact-search-target="empty" hidden>Aucune adresse ne correspond.</p>
      </div>`
  }

  beforeEach(async () => {
    render(true)
    application = Application.start()
    application.register("contact-search", ContactSearchController)
    await Promise.resolve()
  })

  afterEach(() => application.stop())

  const choose = (value) => {
    const household = document.querySelector("select")
    household.value = value
    household.dispatchEvent(new Event("change"))
  }
  const search = (text) => {
    const input = document.querySelector("input")
    input.value = text
    input.dispatchEvent(new Event("input"))
  }
  const shownRows = () => [...document.querySelectorAll("[data-contact-search-target=row]")]
    .filter((line) => !line.closest("li").hidden).map((line) => line.id)
  const shownGroups = () => [...document.querySelectorAll("[data-contact-search-target=group]")]
    .filter((group) => !group.hidden).map((group) => group.id)

  it("keeps the rows of one household and hides the group left empty", () => {
    choose("1")

    expect(shownRows()).toEqual(["payet"])
    expect(shownGroups()).toEqual(["health"])
  })

  it("combines with the search", () => {
    choose("2")
    search("santé")

    expect(shownRows()).toEqual(["pharmacie"])
  })

  it("shows everything again on 'Tous les foyers'", () => {
    choose("2")
    choose("")

    expect(shownRows()).toEqual(["payet", "pharmacie", "lulu"])
  })

  it("says when the household has no match", () => {
    choose("1")
    search("lulu")

    expect(shownRows()).toEqual([])
    expect(document.querySelector("#empty").hidden).toBe(false)
  })

  it("puts the choice back after a morph that resets the select", () => {
    choose("2")
    document.querySelector("select").value = ""
    document.body.firstElementChild.dispatchEvent(new CustomEvent("turbo:morph", { bubbles: true }))
    application.controllers[0].filter()

    expect(document.querySelector("select").value).toBe("2")
    expect(shownRows()).toEqual(["pharmacie", "lulu"])
  })

  it("follows the select when the household chosen is no longer among its options", () => {
    choose("2")
    document.querySelector("option[value='2']").remove()
    application.controllers[0].filter()

    expect(document.querySelector("select").value).toBe("")
    expect(shownRows()).toEqual(["payet", "pharmacie", "lulu"])
  })

  it("drops the filter when the select is gone after a morph", () => {
    choose("1")
    document.querySelector("select").remove()
    application.controllers[0].filter()

    expect(shownRows()).toEqual(["payet", "pharmacie", "lulu"])
  })
})

