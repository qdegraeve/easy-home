import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import PlaceSearchController from "../../app/javascript/controllers/place_search_controller"

const html = `
  <form data-controller="place-search" data-place-search-url-value="/adresses/suggestions"
        data-place-search-error-value="La recherche ne répond pas.">
    <input data-place-search-target="input" aria-expanded="false"
           data-action="input->place-search#search keydown.enter->place-search#searchNow:prevent">
    <div data-place-search-target="results"></div>
    <p data-place-search-target="status"></p>
    <input data-place-search-target="name" value="">
    <input data-place-search-target="phone" value="0262 00 00 00">
    <input data-place-search-target="address" value="">
    <input data-place-search-target="link" value="">
    <input type="radio" name="category" value="health" data-place-search-target="category">
    <input type="radio" name="category" value="restaurants" data-place-search-target="category">
    <input type="radio" name="category" value="other" data-place-search-target="category" checked>
    <input name="notes" value="À savoir déjà saisi">
  </form>
`

const suggestion = `
  <ul role="listbox" data-status="1 lieu trouvé">
    <li><button type="button" role="option" data-action="place-search#choose"
                data-place-search-id-param="place-lulu">Snack Chez Lulu</button></li>
  </ul>
`

const place = {
  name: "Snack Chez Lulu",
  phone: "0262 12 34 56",
  address: "12 Rue des Exemples, 97400 Ville-Exemple",
  url: "https://example.com/lulu",
  category: "restaurants",
}

let application
let sessions

const el = (target) => document.querySelector(`[data-place-search-target="${target}"]`)

const type = (value) => {
  el("input").value = value
  el("input").dispatchEvent(new Event("input"))
}

const sessionOf = (call) => new URL(call[0], "http://localhost").searchParams.get("session")

describe("place-search", () => {
  beforeEach(async () => {
    vi.useFakeTimers()
    sessions = ["session-one", "session-two", "session-three"]
    vi.stubGlobal("crypto", { randomUUID: () => sessions.shift() })
    globalThis.fetch = vi.fn(async (url) => ({
      ok: true,
      text: async () => suggestion,
      json: async () => place,
    }))
    document.body.innerHTML = html
    application = Application.start()
    application.register("place-search", PlaceSearchController)
    await vi.waitFor(() => expect(application.controllers).toHaveLength(1))
  })

  afterEach(() => {
    application.stop()
    vi.useRealTimers()
    vi.unstubAllGlobals()
  })

  it("does not query the server under three characters", async () => {
    type("ch")
    await vi.runAllTimersAsync()

    expect(fetch).not.toHaveBeenCalled()
  })

  it("sends the household chosen in the form, if the form has a choice", async () => {
    document.querySelector("form").insertAdjacentHTML(
      "afterbegin",
      '<select data-place-search-target="household"><option value="7" selected>La Case</option></select>'
    )

    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)

    expect(new URL(fetch.mock.calls[0][0]).searchParams.get("household_id")).toBe("7")
  })

  it("sends no household without a choice", async () => {
    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)

    expect(new URL(fetch.mock.calls[0][0]).searchParams.has("household_id")).toBe(false)
  })

  it("waits 400 ms without typing, then queries once", async () => {
    type("chez")
    await vi.advanceTimersByTimeAsync(399)
    type("chez lulu")
    await vi.advanceTimersByTimeAsync(399)
    expect(fetch).not.toHaveBeenCalled()

    await vi.advanceTimersByTimeAsync(1)

    expect(fetch).toHaveBeenCalledTimes(1)
    expect(fetch.mock.calls[0][0].toString()).toContain("q=chez+lulu")
    expect(el("results").innerHTML).toContain("Snack Chez Lulu")
    expect(el("input").getAttribute("aria-expanded")).toBe("true")
  })

  it("announces how many places were found in the status region, or none", async () => {
    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)
    expect(el("status").textContent).toBe("1 lieu trouvé")

    fetch.mockResolvedValueOnce({
      ok: true,
      text: async () => '<p data-status="Aucun lieu trouvé">Aucun lieu trouvé. Remplis l\'adresse toi-même.</p>',
    })
    type("zzzzz")
    await vi.advanceTimersByTimeAsync(400)

    expect(el("status").textContent).toBe("Aucun lieu trouvé")
  })

  it("aborts the previous request when a new one starts", async () => {
    const signals = []
    fetch.mockImplementation((url, { signal }) => {
      signals.push(signal)
      return new Promise(() => {})
    })

    type("chez")
    await vi.advanceTimersByTimeAsync(400)
    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)

    expect(signals).toHaveLength(2)
    expect(signals[0].aborted).toBe(true)
    expect(signals[1].aborted).toBe(false)
  })

  it("searches at once on Enter, without submitting the form", async () => {
    el("input").value = "chez lulu"
    const enter = new KeyboardEvent("keydown", { key: "Enter", cancelable: true, bubbles: true })
    el("input").dispatchEvent(enter)
    await vi.advanceTimersByTimeAsync(0)

    expect(enter.defaultPrevented).toBe(true)
    expect(fetch).toHaveBeenCalledTimes(1)
  })

  it("sends the same session token with every suggestion request and with the details, then a new one", async () => {
    type("chez")
    await vi.advanceTimersByTimeAsync(400)
    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)
    el("results").querySelector("button").click()
    await vi.advanceTimersByTimeAsync(0)

    const [first, second, details] = fetch.mock.calls
    const tokens = [sessionOf(first), sessionOf(second), sessionOf(details)]
    expect(tokens).toEqual(["session-one", "session-one", "session-one"])
    expect(new URL(details[0], "http://localhost").pathname).toBe("/adresses/suggestions/place-lulu")

    type("dr payet")
    await vi.advanceTimersByTimeAsync(400)

    expect(sessionOf(fetch.mock.calls[3])).toBe("session-two")
  })

  it("fills the name, phone, address, link and category of the chosen place, and leaves the rest", async () => {
    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)
    el("results").querySelector("button").click()
    await vi.advanceTimersByTimeAsync(0)

    expect(el("name").value).toBe("Snack Chez Lulu")
    expect(el("phone").value).toBe("0262 12 34 56")
    expect(el("address").value).toBe("12 Rue des Exemples, 97400 Ville-Exemple")
    expect(el("link").value).toBe("https://example.com/lulu")
    expect(document.querySelector("input[value=restaurants]").checked).toBe(true)
    expect(document.querySelector("input[value=other]").checked).toBe(false)
    expect(document.querySelector("[name=notes]").value).toBe("À savoir déjà saisi")
    expect(el("results").innerHTML).toBe("")
  })

  it("shows a short message and keeps the form as it is when the server fails", async () => {
    fetch.mockResolvedValueOnce({ ok: false, status: 429 })

    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)

    expect(el("status").textContent).toBe("La recherche ne répond pas.")
    expect(el("results").innerHTML).toBe("")
  })

  it("shows the message when the details fail, without filling anything", async () => {
    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)
    fetch.mockResolvedValueOnce({ ok: false, status: 502 })
    el("results").querySelector("button").click()
    await vi.advanceTimersByTimeAsync(0)

    expect(el("status").textContent).toBe("La recherche ne répond pas.")
    expect(el("name").value).toBe("")
    expect(el("phone").value).toBe("0262 00 00 00")
  })

  it("shows the message when offline", async () => {
    fetch.mockRejectedValueOnce(new TypeError("Failed to fetch"))

    type("chez lulu")
    await vi.advanceTimersByTimeAsync(400)

    expect(el("status").textContent).toBe("La recherche ne répond pas.")
  })
})
