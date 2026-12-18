import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it } from "vitest"
import RecipeListController from "../../app/javascript/controllers/recipe_list_controller"

describe("list of the recipes", () => {
  let application

  const card = (id, attributes) => {
    // An empty value is an attribute the server leaves out (Rails omits a nil data attribute).
    const data = Object.entries(attributes)
      .filter(([, value]) => value !== "")
      .map(([key, value]) => `data-${key}="${value}"`)
      .join(" ")
    return `<li id="${id}" data-recipe-list-target="card" ${data}></li>`
  }

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="recipe-list" data-action="turbo:morph@document->recipe-list#apply"
           data-recipe-list-filtered-value="%{shown} sur %{total}">
        <input data-recipe-list-target="input" data-action="input->recipe-list#apply">
        <button id="all" data-recipe-list-target="courseChip" data-action="recipe-list#chooseCourse"
                data-recipe-list-course-param="">Tout</button>
        <button id="dessert" data-recipe-list-target="courseChip" data-action="recipe-list#chooseCourse"
                data-recipe-list-course-param="dessert">Dessert</button>
        <button id="quick" data-recipe-list-target="flagChip" data-action="recipe-list#toggle"
                data-recipe-list-flag-param="quick">30 min</button>
        <button id="easy" data-recipe-list-target="flagChip" data-action="recipe-list#toggle"
                data-recipe-list-flag-param="easy">Facile</button>
        <button id="vegetarian" data-recipe-list-target="flagChip" data-action="recipe-list#toggle"
                data-recipe-list-flag-param="vegetarian">Végétarien</button>
        <select data-recipe-list-target="sort" data-action="recipe-list#apply">
          <option value="favorites">Préférées</option>
          <option value="oldest">Anciennes</option>
          <option value="quickest">Rapides</option>
          <option value="alphabetical">A à Z</option>
        </select>
        <select id="household" data-recipe-list-target="household" data-action="recipe-list#apply">
          <option value="">Tous les foyers</option>
          <option value="1">La Case</option>
          <option value="2">Le Gîte</option>
        </select>
        <span data-recipe-list-target="count" data-total="4">4</span>
        <ul data-recipe-list-target="grid">
          ${card("rougail", {
            household: 1, position: 0, "search-text": "rougail saucisses saucisses tomates", name: "rougail saucisses",
            course: "main", minutes: 55, easy: "false", vegetarian: "false", average: "1.5",
            "last-cooked": "2026-12-02",
          })}
          ${card("tarte", {
            household: 2, position: 1, "search-text": "tarte aux pommes pommes beurre", name: "tarte aux pommes",
            course: "dessert", minutes: 25, easy: "true", vegetarian: "true", average: "2.0",
            "last-cooked": "2026-11-10",
          })}
          ${card("salade", {
            household: 1, position: 2, "search-text": "salade verte", name: "salade verte",
            course: "starter", minutes: 10, easy: "true", vegetarian: "true", average: "", "last-cooked": "",
          })}
          ${card("curry", {
            household: 2, position: 3, "search-text": "curry de poulet", name: "curry de poulet",
            course: "main", minutes: 40, easy: "true", vegetarian: "false", average: "1.5",
            "last-cooked": "2026-10-01",
          })}
        </ul>
        <div data-recipe-list-target="empty" hidden>
          <button id="reset" data-action="recipe-list#reset">Tout afficher</button>
        </div>
      </div>`
    application = Application.start()
    application.register("recipe-list", RecipeListController)
    await Promise.resolve()
  })

  afterEach(() => application.stop())

  const click = (id) => document.getElementById(id).click()
  const search = (text) => {
    const input = document.querySelector("input")
    input.value = text
    input.dispatchEvent(new Event("input"))
  }
  const sortBy = (key) => {
    const select = document.querySelector("select")
    select.value = key
    select.dispatchEvent(new Event("change"))
  }
  const order = () => [...document.querySelectorAll("li")].map((li) => li.id)
  const shown = () => [...document.querySelectorAll("li")].filter((li) => !li.hidden).map((li) => li.id)
  const count = () => document.querySelector("[data-recipe-list-target=count]").textContent

  it("sorts by the favorites of the household first: best average, none last, then by name", () => {
    expect(order()).toEqual(["tarte", "curry", "rougail", "salade"])
  })

  it("puts a recipe without any opinion after the rated ones, whatever its name", () => {
    document.getElementById("salade").setAttribute("data-name", "aaa")

    document.dispatchEvent(new Event("turbo:morph"))

    expect(order()).toEqual(["tarte", "curry", "rougail", "salade"])
  })

  it("searches the name and the ingredients, ignoring accents and case", () => {
    search("  POMMES ")
    expect(shown()).toEqual(["tarte"])

    search("Sàucisses")
    expect(shown()).toEqual(["rougail"])
  })

  it("filters by course, then by 'quick', 'easy' and 'vegetarian' together", () => {
    click("dessert")
    expect(shown()).toEqual(["tarte"])
    expect(document.getElementById("dessert").getAttribute("aria-pressed")).toBe("true")
    expect(document.getElementById("all").getAttribute("aria-pressed")).toBe("false")

    click("all")
    click("quick")
    expect(shown()).toEqual(["tarte", "salade"])

    click("vegetarian")
    click("easy")
    expect(shown()).toEqual(["tarte", "salade"])
    expect(document.getElementById("vegetarian").getAttribute("aria-pressed")).toBe("true")

    click("quick")
    click("vegetarian")
    expect(shown()).toEqual(["tarte", "curry", "salade"])
  })

  it("sorts: longest ago (never first), quickest, alphabetical", () => {
    sortBy("oldest")
    expect(order()).toEqual(["salade", "curry", "tarte", "rougail"])

    sortBy("quickest")
    expect(order()).toEqual(["salade", "tarte", "curry", "rougail"])

    sortBy("alphabetical")
    expect(order()).toEqual(["curry", "rougail", "salade", "tarte"])
  })

  it("counts the recipes, and 'x sur y' once something is asked", () => {
    expect(count()).toBe("4")

    click("easy")
    expect(count()).toBe("3 sur 4")

    click("easy")
    expect(count()).toBe("4")
  })

  it("says when nothing matches, and 'Tout afficher' clears the search and the filters but keeps the sort", () => {
    sortBy("alphabetical")
    search("introuvable")
    click("dessert")
    expect(shown()).toEqual([])
    expect(document.querySelector("[data-recipe-list-target=empty]").hidden).toBe(false)
    expect(count()).toBe("0 sur 4")

    click("reset")
    expect(shown()).toEqual(["curry", "rougail", "salade", "tarte"])
    expect(document.querySelector("input").value).toBe("")
    expect(document.querySelector("[data-recipe-list-target=empty]").hidden).toBe(true)
    expect(document.querySelector("select").value).toBe("alphabetical")
  })

  const chooseHousehold = (value) => {
    const select = document.getElementById("household")
    select.value = value
    select.dispatchEvent(new Event("change"))
  }

  it("keeps the recipes of one household, with the other filters and the count", () => {
    chooseHousehold("1")
    expect(shown()).toEqual(["rougail", "salade"])
    expect(count()).toBe("2 sur 4")

    click("easy")
    expect(shown()).toEqual(["salade"])

    chooseHousehold("")
    expect(shown()).toEqual(["tarte", "curry", "salade"])
    expect(count()).toBe("3 sur 4")
  })

  it("clears the household with 'Tout afficher'", () => {
    chooseHousehold("2")
    search("zzz")
    expect(shown()).toEqual([])

    click("reset")

    expect(document.getElementById("household").value).toBe("")
    expect(shown().length).toBe(4)
    expect(count()).toBe("4")
  })

  it("keeps the household chosen after a morph", () => {
    chooseHousehold("2")
    document.getElementById("household").value = ""

    document.dispatchEvent(new Event("turbo:morph"))

    expect(document.getElementById("household").value).toBe("2")
    expect(shown()).toEqual(["tarte", "curry"])
  })

  it("applies again after a morph: the server's order and sort come back, the chosen ones stay", () => {
    sortBy("quickest")
    click("easy")
    const grid = document.querySelector("ul")
    grid.append(...["rougail", "tarte", "salade", "curry"].map((id) => document.getElementById(id)))
    document.querySelector("select").value = "favorites"
    document.getElementById("easy").setAttribute("aria-pressed", "false")

    document.dispatchEvent(new Event("turbo:morph"))

    expect(document.querySelector("select").value).toBe("quickest")
    expect(order()).toEqual(["salade", "tarte", "curry", "rougail"])
    expect(shown()).toEqual(["salade", "tarte", "curry"])
    expect(document.getElementById("easy").getAttribute("aria-pressed")).toBe("true")
  })
})

describe("list of the recipes with a single kitchen", () => {
  let application

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="recipe-list" data-recipe-list-filtered-value="%{shown} sur %{total}">
        <input data-recipe-list-target="input" data-action="input->recipe-list#apply">
        <select data-recipe-list-target="sort" data-action="recipe-list#apply">
          <option value="alphabetical">A à Z</option>
        </select>
        <span data-recipe-list-target="count" data-total="1">1</span>
        <ul data-recipe-list-target="grid">
          <li id="tarte" data-recipe-list-target="card" data-position="0" data-search-text="tarte" data-name="tarte"
              data-course="dessert" data-minutes="25" data-easy="true" data-vegetarian="true"></li>
        </ul>
        <div data-recipe-list-target="empty" hidden></div>
      </div>`
    application = Application.start()
    application.register("recipe-list", RecipeListController)
    await Promise.resolve()
  })

  afterEach(() => application.stop())

  it("shows every recipe without any household select", () => {
    expect(document.getElementById("tarte").hidden).toBe(false)
    expect(document.querySelector("[data-recipe-list-target=count]").textContent).toBe("1")
  })
})
