import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import { Turbo } from "@hotwired/turbo-rails"
import BackgroundSubmitController from "../../app/javascript/controllers/background_submit_controller"

vi.mock("@hotwired/turbo-rails", () => ({ Turbo: { session: { refresh: vi.fn() } } }))

describe("forms of the shopping list, sent in the background", () => {
  let application, answers

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="background-submit" data-action="submit->background-submit#submit">
        <form id="add" action="/courses" method="post">
          <input name="shopping_item[name]" data-background-submit-target="field">
        </form>
        <form id="check" action="/courses/1/check" method="post">
          <input type="hidden" name="_method" value="delete">
          <button>Décocher « Lait »</button>
        </form>
      </div>`
    // Each request waits until the test answers it.
    answers = []
    window.fetch = vi.fn(() => new Promise((resolve, reject) => answers.push({ resolve, reject })))
    Turbo.session.refresh.mockClear()
    application = Application.start()
    application.register("background-submit", BackgroundSubmitController)
    await Promise.resolve()
  })

  // Stopping the application does not disconnect its controllers: the elements are removed first, so that a
  // controller of a test never listens to the turbo:load of the next one.
  afterEach(async () => {
    document.body.innerHTML = ""
    await settle()
    application.stop()
  })

  const field = () => document.querySelector("input[name='shopping_item[name]']")
  const add = (name) => {
    field().value = name
    document.querySelector("#add").requestSubmit()
  }
  const settle = () => new Promise((resolve) => setTimeout(resolve, 0))
  const sent = () => window.fetch.mock.calls.map(([url, options]) => [
    new URL(url).pathname, options.body.get("shopping_item[name]") ?? options.body.get("_method")
  ])

  it("empties the field at once, keeps its focus, and sends what was typed with the header of the server", async () => {
    add("3 avocats")
    await settle()

    expect(field().value).toBe("")
    expect(document.activeElement).toBe(field())
    const [, options] = window.fetch.mock.calls[0]
    expect(options.method).toBe("POST")
    expect(options.headers).toEqual({ "X-Background-Submit": "1" })
    expect(sent()).toEqual([["/courses", "3 avocats"]])
  })

  it("sends nothing for an empty field", async () => {
    add("   ")
    await settle()

    expect(window.fetch).not.toHaveBeenCalled()
  })

  it("sends one after the other, in the order of the gestures, then refreshes the list once", async () => {
    add("lait")
    add("café")
    document.querySelector("#check button").click()
    await settle()
    expect(sent()).toEqual([["/courses", "lait"]])

    answers[0].resolve({ ok: true })
    await settle()
    expect(sent()).toEqual([["/courses", "lait"], ["/courses", "café"]])
    answers[1].resolve({ ok: true })
    await settle()
    expect(sent().at(-1)).toEqual(["/courses/1/check", "delete"])
    expect(Turbo.session.refresh).not.toHaveBeenCalled()

    answers[2].resolve({ ok: true })
    await settle()
    expect(Turbo.session.refresh).toHaveBeenCalledTimes(1)
    expect(Turbo.session.refresh).toHaveBeenCalledWith(document.baseURI)
  })

  it("gives the text back to an empty field when its sending fails, never over what is being typed", async () => {
    add("lait")
    await settle()
    answers[0].reject(new TypeError("offline"))
    await settle()
    expect(field().value).toBe("lait")

    add("café")
    await settle()
    field().value = "beu"
    answers[1].resolve({ ok: false, status: 422 })
    await settle()
    expect(field().value).toBe("beu")
  })

  it("never starts a refresh while one runs: the next one waits for the page to be loaded", async () => {
    add("lait")
    await settle()
    answers[0].resolve({ ok: true })
    await settle()
    add("café")
    await settle()
    answers[1].resolve({ ok: true })
    await settle()
    expect(Turbo.session.refresh).toHaveBeenCalledTimes(1)

    document.dispatchEvent(new Event("turbo:load"))
    expect(Turbo.session.refresh).toHaveBeenCalledTimes(2)
    document.dispatchEvent(new Event("turbo:load"))
    expect(Turbo.session.refresh).toHaveBeenCalledTimes(2)
  })
})
