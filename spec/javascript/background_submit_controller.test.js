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
    // Each request waits until the test answers it, to send several in a row.
    answers = []
    window.fetch = vi.fn(() => new Promise((resolve, reject) => answers.push({ resolve, reject })))
    Turbo.session.refresh.mockClear()
    application = Application.start()
    application.register("background-submit", BackgroundSubmitController)
    await Promise.resolve()
  })

  afterEach(() => application.stop())

  const field = () => document.querySelector("input[name='shopping_item[name]']")
  const add = (name) => {
    field().value = name
    document.querySelector("#add").requestSubmit()
  }
  const settle = () => new Promise((resolve) => setTimeout(resolve, 0))

  it("empties the field at once, keeps its focus, and sends what was typed with the header of the server", () => {
    add("3 avocats")

    expect(field().value).toBe("")
    expect(document.activeElement).toBe(field())
    const [url, options] = window.fetch.mock.calls[0]
    expect(url).toMatch(/\/courses$/)
    expect(options.method).toBe("POST")
    expect(options.headers).toEqual({ "X-Background-Submit": "1" })
    expect(options.body.get("shopping_item[name]")).toBe("3 avocats")
  })

  it("sends nothing for an empty field", () => {
    add("   ")

    expect(window.fetch).not.toHaveBeenCalled()
  })

  it("refreshes the page once, after the last answer, even when one fails", async () => {
    add("lait")
    add("café")
    document.querySelector("#check button").click()
    expect(window.fetch).toHaveBeenCalledTimes(3)
    expect(window.fetch.mock.calls[2][1].body.get("_method")).toBe("delete")

    answers[0].resolve({ ok: true })
    answers[1].reject(new TypeError("offline"))
    await settle()
    expect(Turbo.session.refresh).not.toHaveBeenCalled()

    answers[2].resolve({ ok: true })
    await settle()
    expect(Turbo.session.refresh).toHaveBeenCalledTimes(1)
    expect(Turbo.session.refresh).toHaveBeenCalledWith(window.location.href)
  })

  it("never starts a refresh while one runs: the next one waits for the page to be loaded", async () => {
    add("lait")
    answers[0].resolve({ ok: true })
    await settle()
    add("café")
    answers[1].resolve({ ok: true })
    await settle()
    expect(Turbo.session.refresh).toHaveBeenCalledTimes(1)

    document.dispatchEvent(new Event("turbo:load"))
    expect(Turbo.session.refresh).toHaveBeenCalledTimes(2)
    document.dispatchEvent(new Event("turbo:load"))
    expect(Turbo.session.refresh).toHaveBeenCalledTimes(2)
  })
})
