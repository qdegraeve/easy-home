import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it } from "vitest"
import HistorySearchController, { normalize } from "../../app/javascript/controllers/history_search_controller"

describe("search of the history", () => {
  let application

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="history-search">
        <input data-history-search-target="input" data-action="input->history-search#filter">
        <p data-history-search-target="caption" data-default="De la plus récente à la plus ancienne"
           data-results-one="%{count} tâche" data-results-other="%{count} tâches">De la plus récente</p>
        <ul>
          <li id="waterings" data-history-search-target="summary">Arrosage · 2 plantes</li>
          <li id="petunia" data-history-search-target="row" data-search-only hidden
              data-search-text="arrosage arroser petunia"></li>
          <li id="ph" data-history-search-target="row" data-search-text="mesurer le ph piscine"></li>
          <li id="skimmer" data-history-search-target="row" data-search-text="nettoyer le skimmer piscine"></li>
        </ul>
        <p id="empty" class="hidden" data-history-search-target="empty">Aucune tâche ne correspond.</p>
      </div>`
    application = Application.start()
    application.register("history-search", HistorySearchController)
    await Promise.resolve()
  })

  afterEach(() => application.stop())

  const search = (text) => {
    const input = document.querySelector("input")
    input.value = text
    input.dispatchEvent(new Event("input"))
  }
  const shown = () => [...document.querySelectorAll("li")].filter((line) => !line.hidden).map((line) => line.id)
  const caption = () => document.querySelector("p").textContent

  it("filters as one types, accents and case aside, and counts what it finds", () => {
    search("  PISCINE ")
    expect(shown()).toEqual(["ph", "skimmer"])
    expect(caption()).toBe("2 tâches")

    search("Pétunia")
    expect(shown()).toEqual(["petunia"])
    expect(caption()).toBe("1 tâche")
  })

  it("says when nothing matches, then comes back to the waterings on one line", () => {
    search("tondeuse")
    expect(shown()).toEqual([])
    expect(caption()).toBe("0 tâche")
    expect(document.getElementById("empty").classList.contains("hidden")).toBe(false)

    search("")
    expect(shown()).toEqual(["waterings", "ph", "skimmer"])
    expect(document.getElementById("empty").classList.contains("hidden")).toBe(true)
    expect(caption()).toBe("De la plus récente à la plus ancienne")
  })

  it("normalizes like the server", () => {
    expect(normalize("  Éprouvette   Rouge ")).toBe("eprouvette rouge")
    expect(normalize("Œillet d’Inde")).toBe("œillet d’inde") // like HistoryHelper.searchable: nothing else changed
  })
})
