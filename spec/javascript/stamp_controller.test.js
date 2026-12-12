import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import { Application } from "@hotwired/stimulus"
import StampController, { STAMP_DURATION } from "../../app/javascript/controllers/stamp_controller"

describe("stamp", () => {
  let application

  const send = (resume) => {
    const event = new CustomEvent("turbo:before-fetch-request", { cancelable: true, detail: { resume } })
    document.querySelector("form").dispatchEvent(event)
    return event
  }
  const reduceMotion = (matches) => vi.stubGlobal("matchMedia", () => ({ matches }))

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="stamp">
        <form data-action="turbo:before-fetch-request->stamp#hold turbo:submit-end->stamp#settle"></form>
        <span data-stamp-target="stamp" hidden>Fait</span>
      </div>`
    application = Application.start()
    application.register("stamp", StampController)
    await Promise.resolve()
    vi.useFakeTimers()
  })

  afterEach(() => {
    application.stop()
    vi.useRealTimers()
    vi.unstubAllGlobals()
  })

  it("shows the stamp, then lets the request go", () => {
    reduceMotion(false)
    const resume = vi.fn()
    expect(send(resume).defaultPrevented).toBe(true)
    expect(document.querySelector("span").hidden).toBe(false)
    expect(resume).not.toHaveBeenCalled()
    vi.advanceTimersByTime(STAMP_DURATION)
    expect(resume).toHaveBeenCalledOnce()
  })

  it("takes the stamp off when it could not be done", () => {
    reduceMotion(true)
    const end = (success) => {
      const event = new CustomEvent("turbo:submit-end", { detail: { success } })
      document.querySelector("form").dispatchEvent(event)
    }

    send(vi.fn())
    end(true)
    expect(document.querySelector("span").hidden).toBe(false)
    end(false)
    expect(document.querySelector("span").hidden).toBe(true)
  })

  it("makes the next poster rise, once, not the first one", async () => {
    reduceMotion(true)
    const poster = document.querySelector("[data-controller=stamp]")
    expect(poster.classList.contains("poster-next")).toBe(false)

    send(vi.fn())
    vi.useRealTimers()
    const next = poster.cloneNode(true)
    document.body.append(next)
    await new Promise((resolve) => setTimeout(resolve))
    expect(next.classList.contains("poster-next")).toBe(true)
    next.dispatchEvent(new Event("animationend"))
    expect(next.classList.contains("poster-next")).toBe(false)
  })

  it("does not wait when less motion is asked for", () => {
    reduceMotion(true)
    expect(send(vi.fn()).defaultPrevented).toBe(false)
  })
})
