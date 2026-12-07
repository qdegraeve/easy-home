import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import { Turbo } from "@hotwired/turbo-rails"
// Hoisted above the imports: the controller gets this Turbo.
vi.mock("@hotwired/turbo-rails", () => ({ Turbo: { visit: vi.fn() } }))
import HouseColumnsController, { houseMove } from "../../app/javascript/controllers/house_columns_controller"

describe("houseMove", () => {
  const maison = { depth: 0, key: "/house" }
  const plants = { depth: 1, key: "/plants" }
  const plant = { depth: 2, key: "/plants/1" }

  it("moves forward going deeper, back going up", () => {
    expect(houseMove(maison, plants)).toBe("forward")
    expect(houseMove(plants, plant)).toBe("forward")
    expect(houseMove(plant, plants)).toBe("back")
  })

  it("fades when two levels are crossed at once", () => {
    expect(houseMove(plant, maison)).toBe("jump")
    expect(houseMove(maison, plant)).toBe("jump")
  })

  it("swaps the sheet for another item of the same level", () => {
    expect(houseMove(plant, { depth: 2, key: "/plants/2" })).toBe("same")
  })

  it("does not move for the same page again or a page out of Maison", () => {
    expect(houseMove(plant, { depth: 2, key: "/plants/1" })).toBe("none")
    expect(houseMove(plant, null)).toBe("none")
  })
})

describe("house columns controller", () => {
  let application

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="house-columns" data-house-columns-depth-value="2"
           data-house-columns-key-value="/plants/1" data-house-columns-up-url-value="/plants"
           data-action="turbo:before-render@document->house-columns#prepare keydown.esc@window->house-columns#up">
        <input id="field">
      </div>`
    application = Application.start()
    application.register("house-columns", HouseColumnsController)
    await Promise.resolve()
  })

  afterEach(() => {
    application.stop()
    Turbo.visit.mockClear()
    delete document.documentElement.dataset.houseMove
  })

  const render = (html) => {
    const newBody = document.createElement("body")
    newBody.innerHTML = html
    document.dispatchEvent(new CustomEvent("turbo:before-render", { detail: { newBody } }))
  }

  it("marks the move to the page coming", () => {
    render(`<div data-controller="house-columns" data-house-columns-depth-value="1"
                 data-house-columns-key-value="/plants"></div>`)

    expect(document.documentElement.dataset.houseMove).toBe("back")
  })

  it("leads one level up on Escape, but not from a field or with a dialog open", () => {
    const visit = Turbo.visit

    document.getElementById("field").dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true }))
    expect(visit).not.toHaveBeenCalled()

    document.body.insertAdjacentHTML("beforeend", "<dialog open></dialog>")
    window.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape" }))
    expect(visit).not.toHaveBeenCalled()

    document.querySelector("dialog").remove()
    window.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape" }))
    expect(visit).toHaveBeenCalledWith("/plants")
  })
})
