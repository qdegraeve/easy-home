import { beforeEach, describe, expect, it, vi } from "vitest"

// The module keeps the pages seen: a fresh one for each test.
let wayBack

const visit = (url, action = "advance") => {
  document.dispatchEvent(new CustomEvent("turbo:visit", { detail: { url, action } }))
  window.history.replaceState({}, "", url)
  document.dispatchEvent(new Event("turbo:load"))
}

describe("the way back in a browser", () => {
  beforeEach(async () => {
    vi.resetModules()
    wayBack = await import("../../app/javascript/lib/way_back")
    wayBack.startWayBack()
    window.history.replaceState({}, "", "/today")
    document.dispatchEvent(new Event("turbo:load"))
  })

  it("stays a link on the first page, the one loaded or reloaded", () => {
    expect(wayBack.canGoBack()).toBe(false)
  })

  it("goes back to the page of the app the user came from, through the tabs of a sheet", () => {
    visit("/plants/1")
    expect(wayBack.canGoBack()).toBe(true)

    visit("/plants/1?tab=history", "replace")
    expect(wayBack.canGoBack()).toBe(true)
  })

  it("stays a link after a visit of the page shown, which Turbo replaces", () => {
    visit(window.location.href)

    expect(wayBack.canGoBack()).toBe(false)
  })

  it("never goes back to a form already sent, nor after a restore whose page behind is unknown", () => {
    visit("/plants/1/edit")
    visit("/plants/1")
    expect(wayBack.canGoBack()).toBe(false)

    visit("/today", "restore")
    expect(wayBack.canGoBack()).toBe(false)
  })

  it("never goes back to a page left by sending a form, but does after a form of the dialog", () => {
    visit("/plants/1")
    const form = document.createElement("form")
    document.body.append(form)
    form.dispatchEvent(new CustomEvent("turbo:submit-end", { bubbles: true, detail: { success: true } }))
    visit("/plants/1?archived=1")
    expect(wayBack.canGoBack()).toBe(false)

    visit("/plants/2")
    document.body.innerHTML = "<turbo-frame id='modal'><form></form></turbo-frame>"
    document.querySelector("form")
      .dispatchEvent(new CustomEvent("turbo:submit-end", { bubbles: true, detail: { success: true } }))
    visit("/plants/3")
    expect(wayBack.canGoBack()).toBe(true)
  })
})
