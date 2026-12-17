import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import FullscreenController from "../../app/javascript/controllers/fullscreen_controller"

describe("fullscreen controller", () => {
  let application
  let element

  const setFullscreen = (value) => Object.defineProperty(document, "fullscreenElement", { value, configurable: true })

  async function start(enabled = true) {
    Object.defineProperty(document, "fullscreenEnabled", { value: enabled, configurable: true })
    document.body.innerHTML = `
      <button hidden data-controller="fullscreen" data-action="fullscreen#toggle"
              data-fullscreen-enter-value="Plein écran" data-fullscreen-exit-value="Quitter le plein écran">
        Plein écran</button>`
    element = document.querySelector("button")
    application = Application.start()
    application.register("fullscreen", FullscreenController)
    await new Promise((resolve) => setTimeout(resolve, 0))
  }

  beforeEach(() => {
    setFullscreen(null)
    document.documentElement.requestFullscreen = vi.fn(async () => {
      setFullscreen(document.documentElement)
      document.dispatchEvent(new Event("fullscreenchange"))
    })
    document.exitFullscreen = vi.fn(async () => {
      setFullscreen(null)
      document.dispatchEvent(new Event("fullscreenchange"))
    })
  })

  afterEach(() => application.stop())

  it("shows the button where the browser offers fullscreen, and does not open it by itself", async () => {
    await start()

    expect(element.hidden).toBe(false)
    expect(document.documentElement.requestFullscreen).not.toHaveBeenCalled()
  })

  it("stays hidden where the browser does not offer it", async () => {
    await start(false)

    expect(element.hidden).toBe(true)
  })

  it("enters fullscreen on a tap, then leaves it, the label following", async () => {
    await start()

    element.click()
    await new Promise((resolve) => setTimeout(resolve, 0))
    expect(document.documentElement.requestFullscreen).toHaveBeenCalled()
    expect(element.textContent).toBe("Quitter le plein écran")
    expect(element.getAttribute("aria-pressed")).toBe("true")

    element.click()
    await new Promise((resolve) => setTimeout(resolve, 0))
    expect(document.exitFullscreen).toHaveBeenCalled()
    expect(element.textContent).toBe("Plein écran")
  })

  it("follows the user leaving it with Escape", async () => {
    await start()
    element.click()
    await new Promise((resolve) => setTimeout(resolve, 0))

    setFullscreen(null)
    document.dispatchEvent(new Event("fullscreenchange"))

    expect(element.textContent).toBe("Plein écran")
  })

  it("leaves fullscreen when the page is left", async () => {
    await start()
    element.click()
    await new Promise((resolve) => setTimeout(resolve, 0))

    document.body.innerHTML = ""
    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(document.exitFullscreen).toHaveBeenCalled()
  })
})
