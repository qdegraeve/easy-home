import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import { Turbo } from "@hotwired/turbo-rails"
import BackgroundSubmitController from "../../app/javascript/controllers/background_submit_controller"

vi.mock("@hotwired/turbo-rails", () => ({ Turbo: { morphChildren: vi.fn() } }))

const LIST = `
  <div data-controller="background-submit" data-action="submit->background-submit#submit"
       data-background-submit-offline-message-value="Pas envoyé."
       data-background-submit-refused-message-value="Refusé."
       data-background-submit-not-added-message-value="Pas ajouté :"
       data-background-submit-waiting-one-message-value="COUNT coche en attente"
       data-background-submit-waiting-other-message-value="COUNT coches en attente"
       data-background-submit-storage-key-value="checks-1">
    <form id="add" action="/courses" method="post">
      <input name="shopping_item[name]" data-background-submit-target="field">
    </form>
    <p role="alert" hidden data-background-submit-target="status"></p>
    <p role="status" hidden data-background-submit-target="waiting"></p>
    <ul data-background-submit-target="pendingList"></ul>
    <template data-background-submit-target="pendingTemplate"><li><span data-name></span></li></template>
    <form id="check" action="/courses/1/check" method="post" data-background-submit-toggle>
      <input type="hidden" name="_method" value="delete">
      <button aria-pressed="true" aria-label="Décocher « Lait »"
              data-label-pressed="Décocher « Lait »" data-label-unpressed="Cocher « Lait »"></button>
    </form>
    <form id="check-2" action="/courses/2/check" method="post" data-background-submit-toggle>
      <input type="hidden" name="_method" value="post">
      <button aria-pressed="false" aria-label="Cocher « Café »"
              data-label-pressed="Décocher « Café »" data-label-unpressed="Cocher « Café »"></button>
    </form>
    <form id="clear" action="/courses/clearance" method="post" data-background-submit-ignore></form>
  </div>`

describe("forms of the shopping list, sent in the background", () => {
  let application, answers

  beforeEach(async () => {
    window.localStorage.clear()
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
  const answer = async (index, response = { ok: true, headers: new Headers() }) => {
    answers[index].resolve(response)
    await settle()
  }
  const clearSubmit = () => {
    const event = new Event("submit", { bubbles: true, cancelable: true })
    document.querySelector("#clear").dispatchEvent(event)
    return event.defaultPrevented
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
      expect(answers[0].options.headers).toEqual({ "X-Background-Submit": "1", "X-CSRF-Token": "" })
      expect(answers[0].options.signal).toBeInstanceOf(AbortSignal)
      expect(sent()).toEqual([["/courses", "  3 avocats "]])
    })

  it("sends nothing for an empty field, and leaves to Turbo a form marked to be ignored", async () => {
    add("   ")
    await settle()

    expect(window.fetch).not.toHaveBeenCalled()
    expect(clearSubmit()).toBe(false)
  })

  it("holds the clearing until the checks before it are sent, then lets Turbo send it", async () => {
    const submitted = vi.spyOn(document.querySelector("#clear"), "requestSubmit").mockImplementation(() => {})
    button().click()
    expect(clearSubmit()).toBe(true)
    await settle()
    expect(submitted).not.toHaveBeenCalled()

    await answer(0)
    expect(submitted).toHaveBeenCalledTimes(1)
    expect(refreshes()).toHaveLength(0)
  })

  it("checks or unchecks at once, a second tap undoes the first, and only the last one goes", async () => {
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
    expect(sent()).toEqual([["/courses/1/check", "post"]])
    expect(window.localStorage.length).toBe(0)
  })

  it("keeps a check made without network checked, says it waits, and sends it when the network is back",
    async () => {
      const counts = []
      document.addEventListener("background-submit:counted", ({ detail }) => counts.push(detail.count))
      const waiting = () => document.querySelector("[role=status]")
      const second = () => document.querySelector("#check-2 button")

      second().click()
      await settle()
      answers[0].reject(new TypeError("offline"))
      await settle()
      button().click()
      await settle()
      answers[1].reject(new TypeError("offline"))
      await settle()

      expect(second().getAttribute("aria-pressed")).toBe("true")
      expect(button().getAttribute("aria-pressed")).toBe("false")
      expect(counts.slice(-2)).toEqual([2, 1])
      expect(waiting().hidden).toBe(false)
      expect(waiting().textContent).toBe("2 coches en attente")
      expect(status().hidden).toBe(true)
      expect(JSON.parse(window.localStorage.getItem("checks-1")))
        .toEqual([["http://localhost:3000/courses/2/check", "post"], ["http://localhost:3000/courses/1/check", "delete"]])

      window.dispatchEvent(new Event("online"))
      await settle()
      await answer(2)
      await answer(3)
      expect(sent().slice(2)).toEqual([["/courses/2/check", "post"], ["/courses/1/check", "delete"]])
      expect(waiting().hidden).toBe(true)
      expect(window.localStorage.length).toBe(0)
      expect(refreshes()).toHaveLength(1)
    })

  it("shows again on a refreshed page, and on a page opened again, the checks still waiting", async () => {
    const second = () => document.querySelector("#check-2 button")
    second().click()
    await settle()
    answers[0].reject(new TypeError("offline"))
    await settle()

    broadcastRefresh()
    const morphed = vi.mocked(Turbo.morphChildren)
    morphed.mockImplementationOnce((element) => {
      element.querySelector("#check-2 button").setAttribute("aria-pressed", "false")
    })
    await answer(1, { ok: true, headers: new Headers(), text: async () => `<main>${LIST}</main>` })
    expect(second().getAttribute("aria-pressed")).toBe("true")

    application.stop()
    document.body.innerHTML = LIST
    application = Application.start()
    application.register("background-submit", BackgroundSubmitController)
    await settle()
    expect(second().getAttribute("aria-pressed")).toBe("true")
    expect(sent().at(-1)).toEqual(["/courses/2/check", "post"])
  })

  it("keeps a check the server could not take (restarting, a login page), and tries again 20 s later", async () => {
    vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout"] })
    try {
      button().click()
      await vi.advanceTimersByTimeAsync(0)
      answers[0].resolve({ ok: false, status: 502, headers: new Headers() })
      await vi.advanceTimersByTimeAsync(0)
      expect(button().getAttribute("aria-pressed")).toBe("false")
      expect(window.localStorage.length).toBe(1)

      await vi.advanceTimersByTimeAsync(20000)
      answers[1].resolve({ ok: true, status: 200, redirected: true, headers: new Headers() })
      await vi.advanceTimersByTimeAsync(0)
      expect(window.localStorage.length).toBe(1)
      expect(posts()).toHaveLength(2)
    } finally {
      vi.useRealTimers()
    }
  })

  it("holds the clearing while checks wait, and does not send it when they cannot go", async () => {
    const submitted = vi.spyOn(document.querySelector("#clear"), "requestSubmit").mockImplementation(() => {})
    button().click()
    await settle()
    answers[0].reject(new TypeError("offline"))
    await settle()

    expect(clearSubmit()).toBe(true)
    await settle()
    answers[1].reject(new TypeError("offline"))
    await settle()
    expect(submitted).not.toHaveBeenCalled()
    expect(status().textContent).toBe("Pas envoyé.")

    expect(clearSubmit()).toBe(true)
    await settle()
    await answer(2)
    expect(submitted).toHaveBeenCalledTimes(1)
  })

  it("lets a page left stop for good, and never puts back what another page sent", async () => {
    button().click()
    await settle()
    const left = document.querySelector("[data-controller]")
    left.remove()
    window.localStorage.clear() // sent by the next page meanwhile
    answers[0].reject(new TypeError("offline"))
    await settle()

    expect(window.localStorage.length).toBe(0)
    expect(posts()).toHaveLength(1)
  })

  it("forgets a check refused by the server, says it, and shows the list of the server", async () => {
    button().click()
    await settle()
    await answer(0, { ok: false, status: 404, headers: new Headers() })

    expect(window.localStorage.length).toBe(0)
    expect(status().textContent).toBe("Refusé.")
    expect(refreshes()).toHaveLength(1)
  })

  it("sends one after the other, then fetches the list once and morphs it with the toasts", async () => {
    document.body.insertAdjacentHTML("beforeend", "<div id=\"toasts\"></div>")
    const rendered = vi.fn()
    document.addEventListener("background-submit:rendered", rendered)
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

    const page = `<main>${LIST}</main><div id="toasts"><p>OK</p></div>`
    await answer(2, { ok: true, headers: new Headers(), text: async () => page })
    expect(Turbo.morphChildren).toHaveBeenCalledTimes(2)
    expect(Turbo.morphChildren.mock.calls[0][0]).toBe(document.querySelector("[data-controller]"))
    expect(Turbo.morphChildren.mock.calls[1][0]).toBe(document.getElementById("toasts"))
    expect(rendered).toHaveBeenCalledTimes(1) // after the list is morphed, for what its attributes hold
    document.removeEventListener("background-submit:rendered", rendered)
  })

  it("takes back what failed, says it, and never refreshes the page when nothing was sent", async () => {
    const failures = vi.fn()
    document.addEventListener("background-submit:failed", failures)
    add("lait")
    add("café")
    await settle()
    answers[0].reject(new TypeError("offline"))
    await settle()
    field().value = "beu"
    answers[1].resolve({ ok: false, status: 500 })
    await settle()

    expect(field().value).toBe("beu")
    expect(pendingRows()).toEqual([])
    expect(status().hidden).toBe(false)
    expect(status().textContent).toBe("Refusé. Pas ajouté : café.")
    expect(failures).toHaveBeenCalled()
    document.removeEventListener("background-submit:failed", failures)
    expect(refreshes()).toHaveLength(0)

    field().value = ""
    add("thé")
    await settle()
    answers[2].reject(new TypeError("offline"))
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

    await answer(1, { ok: true, headers: new Headers(), text: async () => `<main>${LIST}</main>` })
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
  it("drops a page that comes back after new gestures, and asks for it again", async () => {
    add("lait")
    await settle()
    await answer(0)
    expect(refreshes()).toHaveLength(1)
    button().click()
    await answer(1, { ok: true, headers: new Headers(), text: async () => `<main>${LIST}</main>` })

    expect(Turbo.morphChildren).not.toHaveBeenCalled()
    expect(button().getAttribute("aria-pressed")).toBe("false")
    await answer(2)
    expect(refreshes()).toHaveLength(2)
  })

  it("keeps naming an article not added through later sendings, until it is added again", async () => {
    add("lait")
    await settle()
    field().value = "beu"
    answers[0].reject(new TypeError("offline"))
    await settle()
    field().value = ""
    add("café")
    await settle()
    await answer(1)
    expect(status().textContent).toBe("Pas ajouté : lait.")

    add("lait")
    await settle()
    await answer(3)
    expect(status().hidden).toBe(true)
  })

  it("says a refusal of the server, a redirect included, apart from a lost network", async () => {
    add("lait")
    await settle()
    await answer(0, { ok: true, headers: new Headers(), redirected: true })

    expect(field().value).toBe("lait")
    expect(status().textContent).toBe("Refusé.")
  })

  it("keeps the text of the field through a refresh, with or without the focus", () => {
    const event = new CustomEvent("turbo:before-morph-attribute", {
      bubbles: true, cancelable: true, detail: { attributeName: "value" }
    })
    field().dispatchEvent(event)

    expect(event.defaultPrevented).toBe(true)
  })

  it("refreshes the list when the page comes back on screen", () => {
    Object.defineProperty(document, "visibilityState", { value: "visible", configurable: true })
    document.dispatchEvent(new Event("visibilitychange"))

    expect(refreshes()).toHaveLength(1)
  })

  it("hides the row of an article taken out at once, and shows it again when the sending fails", async () => {
    document.querySelector("[data-controller]").insertAdjacentHTML("beforeend", `
      <ul><li id="row"><form id="remove" action="/courses/1" method="post" data-background-submit-remove>
        <input type="hidden" name="_method" value="delete"><button>Retirer</button>
      </form></li></ul>`)
    document.querySelector("#remove button").click()
    expect(document.getElementById("row").hidden).toBe(true)

    await settle()
    expect(posts()[0].options.body.get("_method")).toBe("delete")
    answers[0].reject(new TypeError("offline"))
    await settle()
    expect(document.getElementById("row").hidden).toBe(false)
  })

  describe("the quantity of a row, saved when left or on Enter", () => {
    beforeEach(() => {
      document.querySelector("[data-controller]").insertAdjacentHTML("beforeend", `
        <form id="quantity" action="/courses/1/quantity" method="post"
              data-background-submit-sent="2" data-background-submit-saved="2">
          <input type="text" name="quantity" value="2" data-action="change->background-submit#submitChanged">
        </form>`)
    })

    const quantity = () => document.querySelector("input[name=quantity]")
    const change = (value) => {
      quantity().value = value
      quantity().dispatchEvent(new Event("change", { bubbles: true }))
    }

    it("sends a changed value once, whether Enter then leaving the field, and says the list is busy meanwhile",
      async () => {
        await Promise.resolve() // the action of the field is bound once Stimulus sees it
        change(" 500 g ")
        document.querySelector("#quantity").requestSubmit()
        change("500 g")
        await settle()

        expect(posts().map(({ options }) => options.body.get("quantity"))).toEqual([" 500 g "])
        expect(document.querySelector("[data-controller]").getAttribute("aria-busy")).toBe("true")
        await answer(0)
        expect(document.querySelector("[data-controller]").hasAttribute("aria-busy")).toBe(false)
      })

    it("sends nothing when the value did not change", async () => {
      await Promise.resolve()
      change("2")
      await settle()

      expect(posts()).toHaveLength(0)
    })

    it("puts the value saved back when the sending fails, to be sent again", async () => {
      await Promise.resolve()
      change("6")
      await settle()
      answers[0].reject(new TypeError("offline"))
      await settle()

      expect(quantity().value).toBe("2")
      expect(document.querySelector("#quantity").dataset.backgroundSubmitSent).toBe("2")
      expect(status().textContent).toBe("Pas envoyé.")
    })

    it("puts back the server's value after two failures in a row, and sends the same value again", async () => {
      await Promise.resolve()
      change("6")
      change("7")
      await settle()
      answers[0].reject(new TypeError("offline"))
      await settle()
      answers[1].reject(new TypeError("offline"))
      await settle()
      expect(quantity().value).toBe("2")

      change("6")
      await settle()
      expect(posts().map(({ options }) => options.body.get("quantity"))).toEqual(["6", "7", "6"])
      await answer(2)
      change("2")
      await settle()
      expect(posts()).toHaveLength(4) // the server has 6 now: 2 is a change
    })

    it("keeps what was typed after a value that failed", async () => {
      await Promise.resolve()
      change("6")
      await settle()
      quantity().value = "8"
      answers[0].reject(new TypeError("offline"))
      await settle()

      expect(quantity().value).toBe("8")
    })
  })

  describe("Où l'acheter ?, for an article added without a store", () => {
    const PLACE = `
      <div id="shopping_item_7" data-name="Ampoule"></div>
      <template data-background-submit-target="placeTemplate" data-url="/courses/ITEM_ID/placement"
                data-label="Où acheter « ITEM_NAME » ?">
        <div role="group" data-place>
          <form method="post"><input type="hidden" name="store_id" value="1"><button>Leclerc</button></form>
        </div>
      </template>
      <p data-background-submit-target="announcer"></p>`
    const group = () => document.querySelector("#shopping_item_7 [data-place]")
    const offer = async () => {
      add("ampoule")
      await vi.advanceTimersByTimeAsync(0)
      answers.at(-1).resolve({ ok: true, headers: new Headers({ "X-Background-Place": "7" }) })
      await vi.advanceTimersByTimeAsync(0)
    }

    beforeEach(() => {
      vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout"] })
      document.head.insertAdjacentHTML("beforeend", "<meta name=\"csrf-token\" content=\"page-token\">")
      document.querySelector("[data-controller]").insertAdjacentHTML("beforeend", PLACE)
    })

    afterEach(() => {
      document.querySelector("meta[name=csrf-token]").remove()
      vi.useRealTimers()
    })

    it("puts a copy of the stores in its row, with its name and address, says it, and sends the page's token",
      async () => {
        await offer()

        expect(answers[0].options.headers["X-CSRF-Token"]).toBe("page-token")
        expect(group().getAttribute("aria-label")).toBe("Où acheter « Ampoule » ?")
        expect(group().querySelector("form").getAttribute("action")).toBe("/courses/7/placement")
        expect(document.querySelector("[data-background-submit-target=announcer]").textContent)
          .toBe("Où acheter « Ampoule » ?")
      })

    it("takes it away after 8 s, never while the focus is inside", async () => {
      await offer()
      group().dispatchEvent(new FocusEvent("focusin", { bubbles: true }))
      await vi.advanceTimersByTimeAsync(10000)
      expect(group()).not.toBeNull()

      group().dispatchEvent(new FocusEvent("focusout", { bubbles: true, relatedTarget: null }))
      await vi.advanceTimersByTimeAsync(8000)
      expect(group()).toBeNull()
    })

    it("takes it away at once for a new article", async () => {
      await offer()
      add("pain")

      expect(group()).toBeNull()
    })
  })
})
