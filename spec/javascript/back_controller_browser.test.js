import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"

const wayBack = vi.hoisted(() => ({ canGoBack: vi.fn() }))
vi.mock("../../app/javascript/lib/way_back", () => wayBack)

import BackController from "../../app/javascript/controllers/back_controller"

describe("the way back, in a browser", () => {
  let application

  beforeEach(async () => {
    document.body.innerHTML = `<a href="/plants" data-controller="back" data-action="back#back">Retour</a>`
    application = Application.start()
    application.register("back", BackController)
    await new Promise((resolve) => setTimeout(resolve, 0))
    vi.spyOn(window.history, "back").mockImplementation(() => {})
  })

  afterEach(() => {
    application.stop()
    vi.restoreAllMocks()
  })

  const click = () => {
    const event = new MouseEvent("click", { bubbles: true, cancelable: true })
    document.querySelector("a").dispatchEvent(event)
    return event
  }

  it("goes back in the history when the page behind is one of the app", () => {
    wayBack.canGoBack.mockReturnValue(true)

    expect(click().defaultPrevented).toBe(true)
    expect(window.history.back).toHaveBeenCalled()
  })

  it("leaves a new tab to the browser", () => {
    wayBack.canGoBack.mockReturnValue(true)
    const event = new MouseEvent("click", { bubbles: true, cancelable: true, metaKey: true })
    document.querySelector("a").dispatchEvent(event)

    expect(window.history.back).not.toHaveBeenCalled()
  })

  it("follows the link otherwise", () => {
    wayBack.canGoBack.mockReturnValue(false)

    expect(click().defaultPrevented).toBe(false)
    expect(window.history.back).not.toHaveBeenCalled()
  })
})
