import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import { Turbo } from "@hotwired/turbo-rails"
import BackgroundSubmitController from "../../app/javascript/controllers/background_submit_controller"

vi.mock("@hotwired/turbo-rails", () => ({ Turbo: { morphChildren: vi.fn() } }))

const LIST = `
  <div data-controller="background-submit" data-action="submit->background-submit#submit"
       data-background-submit-failed-message-value="Pas envoyé."
       data-background-submit-not-added-message-value="Pas ajouté :">
    <form id="add" action="/courses" method="post">
      <input name="shopping_item[name]" data-background-submit-target="field">
    </form>
    <p role="alert" hidden data-background-submit-target="status"></p>
    <ul data-background-submit-target="pendingList"></ul>
    <template data-background-submit-target="pendingTemplate"><li><span data-name></span></li></template>
    <form id="check" action="/courses/1/check" method="post" data-background-submit-toggle>
      <input type="hidden" name="_method" value="delete">
      <button aria-pressed="true" aria-label="Décocher « Lait »"
              data-label-pressed="Décocher « Lait »" data-label-unpressed="Cocher « Lait »"></button>
    </form>
    <form id="clear" action="/courses/clearance" method="post" data-background-submit-ignore></form>
  </div>`

describe("forms of the shopping list, sent in the background", () => {
  let application, answers

  beforeEach(async () => {
    document.body.innerHTML = LIST
    // Each request waits until the test answers it: the sendings (POST) and the refreshes of the list (GET).
    answers = []
    window.fetch = vi.fn((url, options) => new Promise((resolve, reject) => {
      answers.push({ url, options, resolve, reject })
    }))
    Turbo.morphChildren.mockClear()
    application = Application.start()
    application.register("background-submit", BackgroundSubmitController)
    await Promise.resolve()
  })

  // Stopping the application does not disconnect its controllers: the elements are removed first, so that a
  // controller of a test never listens to the events of the next one.
  afterEach(async () => {
    document.body.innerHTML = ""
    await settle()
    application.stop()
  })

  const settle = () => new Promise((resolve) => setTimeout(resolve, 0))
  const field = () => document.querySelector("input[name='shopping_item[name]']")
  const button = () => document.querySelector("#check button")
  const status = () => document.querySelector("[role=alert]")
  const pendingRows = () => [...document.querySelectorAll("ul li")].map((row) => row.textContent)
  const add = (name) => {
    field().value = name
    document.querySelector("#add").requestSubmit()
  }
  const posts = () => answers.filter(({ options }) => options.method === "POST")
  const refreshes = () => answers.filter(({ options }) => !options.method)
  const sent = () => posts().map(({ url, options }) => [
    new URL(url, document.baseURI).pathname, options.body.get("shopping_item[name]") ?? options.body.get("_method")
  ])
  const answer = async (index, response = { ok: true }) => {
    answers[index].resolve(response)
    await settle()
  }
  const broadcastRefresh = () => {
    const event = new CustomEvent("turbo:before-stream-render", { bubbles: true, detail: { render: vi.fn() } })
    const stream = document.createElement("turbo-stream")
    stream.setAttribute("action", "refresh")
    document.body.append(stream)
    stream.dispatchEvent(event)
    stream.remove()
    event.detail.render()
  }

  it("empties the field at once, keeps its focus, shows the article faded, and sends it marked for the server",
    async () => {
      add("  3 avocats ")
      add("lait")
      await settle()

      expect(field().value).toBe("")
      expect(document.activeElement).toBe(field())
      expect(pendingRows()).toEqual(["3 avocats", "lait"])
      expect(answers[0].options.headers).toEqual({ "X-Background-Submit": "1" })
      expect(answers[0].options.signal).toBeInstanceOf(AbortSignal)
      expect(sent()).toEqual([["/courses", "  3 avocats "]])
    })

  it("sends nothing for an empty field, and leaves to Turbo a form marked to be ignored", async () => {
    add("   ")
    const clear = new Event("submit", { bubbles: true, cancelable: true })
    document.querySelector("#clear").dispatchEvent(clear)
    await settle()

    expect(window.fetch).not.toHaveBeenCalled()
    expect(clear.defaultPrevented).toBe(false)
  })

  it("checks or unchecks at once, and a second tap undoes the first", async () => {
    const method = document.querySelector("#check input[name=_method]")

    button().click()
    expect(button().getAttribute("aria-pressed")).toBe("false")
    expect(button().getAttribute("aria-label")).toBe("Cocher « Lait »")
    expect(method.value).toBe("post")
    button().click()
    expect(button().getAttribute("aria-pressed")).toBe("true")
    expect(method.value).toBe("delete")

    await settle()
    await answer(0)
    expect(sent()).toEqual([["/courses/1/check", "delete"], ["/courses/1/check", "post"]])
  })

  it("sends one after the other, then fetches the list once and morphs it with the toasts", async () => {
    document.body.insertAdjacentHTML("beforeend", "<div id=\"toasts\"></div>")
    add("lait")
    add("café")
    await settle()
    expect(sent()).toEqual([["/courses", "lait"]])

    await answer(0)
    expect(sent()).toEqual([["/courses", "lait"], ["/courses", "café"]])
    expect(refreshes()).toHaveLength(0)
    await answer(1)
    expect(refreshes()).toHaveLength(1)
    expect(refreshes()[0].url).toBe(document.baseURI)

    await answer(2, { ok: true, text: async () => `<main>${LIST}</main><div id="toasts"><p>OK</p></div>` })
    expect(Turbo.morphChildren).toHaveBeenCalledTimes(2)
    expect(Turbo.morphChildren.mock.calls[0][0]).toBe(document.querySelector("[data-controller]"))
    expect(Turbo.morphChildren.mock.calls[1][0]).toBe(document.getElementById("toasts"))
  })

  it("takes back what failed, says it, and never refreshes the page when nothing was sent", async () => {
    add("lait")
    add("café")
    await settle()
    answers[0].reject(new TypeError("offline"))
    await settle()
    field().value = "beu"
    answers[1].resolve({ ok: false, status: 500 })
    await settle()
    button().click()
    await settle()
    answers[2].reject(new TypeError("offline"))
    await settle()

    expect(field().value).toBe("beu")
    expect(pendingRows()).toEqual([])
    expect(button().getAttribute("aria-pressed")).toBe("true")
    expect(status().hidden).toBe(false)
    expect(status().textContent).toBe("Pas envoyé. Pas ajouté : café.")
    expect(refreshes()).toHaveLength(0)

    field().value = ""
    add("thé")
    await settle()
    answers[3].reject(new TypeError("offline"))
    await settle()
    expect(field().value).toBe("thé")
  })

  it("names the articles it could not give back to the field", async () => {
    add("lait")
    await settle()
    field().value = "beu"
    answers[0].reject(new TypeError("offline"))
    await settle()

    expect(status().textContent).toBe("Pas envoyé. Pas ajouté : lait.")
  })

  it("lets a refresh broadcast by another member wait for the sendings, then refreshes once", async () => {
    add("lait")
    await settle()
    broadcastRefresh()
    expect(refreshes()).toHaveLength(0)

    await answer(0)
    expect(refreshes()).toHaveLength(1)
    broadcastRefresh()
    broadcastRefresh()
    expect(refreshes()).toHaveLength(1)

    await answer(1, { ok: true, text: async () => `<main>${LIST}</main>` })
    expect(refreshes()).toHaveLength(2)
    expect(Turbo.morphChildren).toHaveBeenCalledTimes(1)
  })

  it("refreshes at once on a broadcast when nothing waits, and keeps the page as it is when offline", async () => {
    broadcastRefresh()
    expect(refreshes()).toHaveLength(1)

    answers[0].reject(new TypeError("offline"))
    await settle()
    expect(Turbo.morphChildren).not.toHaveBeenCalled()
    expect(document.querySelector("#check")).not.toBeNull()
  })
})
