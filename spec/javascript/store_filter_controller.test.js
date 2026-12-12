import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it } from "vitest"
import StoreFilterController from "../../app/javascript/controllers/store_filter_controller"

const tick = () => new Promise((resolve) => setTimeout(resolve, 0))

const chip = (label, store, current = false) => `
  <a href="/courses?store=${store || "all"}" ${current ? 'aria-current="true"' : ""}
     data-store-filter-target="chip" data-store-id="${store}" data-store-filter-store-param="${store}"
     data-action="store-filter#choose">${label}</a>`

const column = (store, count, hidden = false) => `
  <div data-store-filter-target="column" data-store-id="${store}" data-count="${count}" ${hidden ? "hidden" : ""}>
    <form data-store-filter-target="addHere"></form>
  </div>`

describe("the store chips of the shopping list", () => {
  let application

  const fixture = (selected = "") => `
      <div data-controller="store-filter" data-store-filter-selected-value="${selected}"
           data-action="background-submit:rendered->store-filter#reapply"
           data-store-filter-cookie-value="shopping_store"
           data-store-filter-placeholder-value="Ajouter un article…"
           data-store-filter-placeholder-store-value="Ajouter chez STORE…"
           data-store-filter-empty-title-value="Rien à acheter"
           data-store-filter-empty-store-title-value="Rien à acheter chez STORE">
        <nav data-store-filter-target="nav" class="lg:hidden">
          ${chip("Tout", "", true)}${chip("Supermarché", "1")}${chip("Pharmacie", "2")}
        </nav>
        <div data-store-filter-target="autocomplete" data-shopping-autocomplete-selected-store-value="">
          <input type="hidden" data-store-filter-target="store" value="">
          <input data-store-filter-target="field" placeholder="Ajouter un article…">
        </div>
        <div data-store-filter-target="empty" hidden><span data-store-filter-target="emptyTitle">Rien</span></div>
        ${column("1", 2)}${column("2", 0)}${column("", 1)}
      </div>`

  const render = (selected = "") => {
    document.body.innerHTML = fixture(selected)
  }

  const columns = () => [...document.querySelectorAll("[data-store-filter-target=column]")]
    .map((element) => [element.dataset.storeId, element.hidden])
  const current = () => document.querySelector("[aria-current=true]").textContent
  const tap = (label) => {
    const link = [...document.querySelectorAll("a")].find((candidate) => candidate.textContent === label)
    const click = new MouseEvent("click", { bubbles: true, cancelable: true })
    link.dispatchEvent(click)
    return click
  }
  // Happy DOM drops a cookie just expired (max-age=0) only once its millisecond is over: empty until then.
  const kept = () => document.cookie.split("; ").find((cookie) => /^shopping_store=./.test(cookie))

  beforeEach(() => {
    document.cookie = "shopping_store=; path=/; max-age=0"
    window.history.replaceState(null, "", "/courses")
  })

  afterEach(() => {
    application?.stop()
    document.body.innerHTML = ""
  })

  const start = async () => {
    application = Application.start()
    application.register("store-filter", StoreFilterController)
    await tick()
  }

  it("shows a store and N'importe où, where the articles typed then go, without following the link", async () => {
    render()
    await start()

    const click = tap("Pharmacie")
    await tick()

    expect(click.defaultPrevented).toBe(true)
    expect(current()).toBe("Pharmacie")
    expect(columns()).toEqual([["1", true], ["2", false], ["", false]])
    expect(document.querySelector("[data-store-filter-target=store]").value).toBe("2")
    const field = document.querySelector("[data-store-filter-target=field]")
    expect(field.placeholder).toBe("Ajouter chez Pharmacie…")
    expect(field.getAttribute("aria-label")).toBe("Ajouter chez Pharmacie…")
    expect(document.querySelector("[data-store-filter-target=autocomplete]")
      .getAttribute("data-shopping-autocomplete-selected-store-value")).toBe("Pharmacie")
    expect([...document.querySelectorAll("form")].every((form) => form.hidden)).toBe(true)
    expect(document.querySelector("nav").classList.contains("lg:hidden")).toBe(false)
    expect(kept()).toBe("shopping_store=2")
  })

  it("says when nothing is to buy in the store chosen, and brings everything back with Tout", async () => {
    render()
    await start()

    tap("Supermarché")
    await tick()
    expect(document.querySelector("[data-store-filter-target=empty]").hidden).toBe(true)

    render()
    document.querySelector("[data-store-filter-target=column][data-store-id='']").dataset.count = "0"
    document.querySelector("[data-store-filter-target=column][data-store-id='1']").dataset.count = "0"
    tap("Supermarché")
    await tick()
    expect(document.querySelector("[data-store-filter-target=empty]").hidden).toBe(false)
    expect(document.querySelector("[data-store-filter-target=emptyTitle]").textContent)
      .toBe("Rien à acheter chez Supermarché")

    tap("Tout")
    await tick()
    expect(current()).toBe("Tout")
    expect(columns()).toEqual([["1", false], ["2", false], ["", false]])
    expect(document.querySelector("[data-store-filter-target=store]").value).toBe("")
    expect(document.querySelector("[data-store-filter-target=field]").placeholder).toBe("Ajouter un article…")
    expect(document.querySelector("[data-store-filter-target=emptyTitle]").textContent).toBe("Rien à acheter")
    expect(document.querySelector("nav").classList.contains("lg:hidden")).toBe(true)
    expect(kept()).toBeUndefined()
  })

  it("takes back a former chip that a refresh of the list brings, the cookie being the truth", async () => {
    render()
    await start()
    tap("Pharmacie")
    await tick()
    const list = document.querySelector("[data-controller=store-filter]")

    // A refresh fetched before the tap, morphed into the list only (background_submit_controller.js): the children
    // come back as the server rendered them with the former cookie, the attributes of the list stay as they are.
    const former = new DOMParser().parseFromString(fixture(), "text/html").querySelector("[data-controller]")
    list.replaceChildren(...former.childNodes)
    await tick()
    expect(current()).toBe("Tout")
    list.dispatchEvent(new CustomEvent("background-submit:rendered", { bubbles: true }))

    expect(current()).toBe("Pharmacie")
    expect(columns()).toEqual([["1", true], ["2", false], ["", false]])
    expect(document.querySelector("[data-store-filter-target=store]").value).toBe("2")
  })

  it("takes back a former chip that a refresh of the whole page brings, the cookie being the truth", async () => {
    render()
    await start()
    tap("Pharmacie")
    await tick()

    // A refresh fetched before the tap, morphed in.
    document.querySelector("[data-controller=store-filter]").setAttribute("data-store-filter-selected-value", "")
    await tick()

    expect(current()).toBe("Pharmacie")
    expect(columns()).toEqual([["1", true], ["2", false], ["", false]])
  })

  it("follows the link opened in a new tab", async () => {
    render()
    await start()

    let followed
    const stopNavigation = (event) => {
      followed = !event.defaultPrevented
      event.preventDefault() // no navigation in jsdom
    }
    window.addEventListener("click", stopNavigation, { once: true })
    const link = [...document.querySelectorAll("a")].find((candidate) => candidate.textContent === "Pharmacie")
    link.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true, ctrlKey: true }))

    expect(followed).toBe(true)
    expect(current()).toBe("Tout")
  })

  it("forgets the store of the address once kept, so that a refresh does not choose it again", async () => {
    window.history.replaceState(null, "", "/courses?store=2&other=1")
    document.cookie = "shopping_store=2; path=/" // set by the server with the page
    render("2")
    await start()

    expect(window.location.search).toBe("?other=1")
    expect(current()).toBe("Pharmacie")
  })
})
