import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import WakeLockController from "../../app/javascript/controllers/wake_lock_controller"

// In a browser (no app around): the Screen Wake Lock API, or nothing.
describe("wake lock, in a browser", () => {
  let application
  let sentinels

  const start = async () => {
    document.body.innerHTML =
      `<header data-controller="wake-lock"><span hidden data-wake-lock-target="pill">Écran allumé</span></header>`
    application = Application.start()
    application.register("wake-lock", WakeLockController)
    await new Promise((resolve) => setTimeout(resolve, 0))
  }
  const pill = () => document.querySelector("span")
  const setVisibility = (state) => {
    Object.defineProperty(document, "visibilityState", { value: state, configurable: true })
    document.dispatchEvent(new Event("visibilitychange"))
  }

  beforeEach(() => {
    sentinels = []
    Object.defineProperty(navigator, "wakeLock", {
      configurable: true,
      value: {
        request: vi.fn(async () => {
          const sentinel = new EventTarget()
          sentinel.release = vi.fn(async () => sentinel.dispatchEvent(new Event("release")))
          sentinels.push(sentinel)
          return sentinel
        })
      }
    })
  })

  afterEach(() => {
    application.stop()
    delete navigator.wakeLock
    setVisibility("visible")
  })

  it("asks for the lock when the page opens and shows the pill only then", async () => {
    await start()

    expect(navigator.wakeLock.request).toHaveBeenCalledWith("screen")
    expect(pill().hidden).toBe(false)
  })

  it("asks again when the page comes back, the browser having released the lock", async () => {
    await start()

    sentinels[0].dispatchEvent(new Event("release"))
    await new Promise((resolve) => setTimeout(resolve, 0))
    expect(pill().hidden).toBe(true)

    setVisibility("visible")
    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(navigator.wakeLock.request).toHaveBeenCalledTimes(2)
    expect(pill().hidden).toBe(false)
  })

  it("does not ask twice while it holds the lock", async () => {
    await start()

    setVisibility("visible")
    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(navigator.wakeLock.request).toHaveBeenCalledTimes(1)
  })

  it("releases the lock when the page is left", async () => {
    await start()

    document.body.innerHTML = ""
    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(sentinels[0].release).toHaveBeenCalled()
  })

  it("lets go of a lock granted after the page was left", async () => {
    let grant
    navigator.wakeLock.request.mockImplementation(() => new Promise((resolve) => { grant = resolve }))
    await start()

    document.body.innerHTML = ""
    await new Promise((resolve) => setTimeout(resolve, 0))
    const sentinel = new EventTarget()
    sentinel.release = vi.fn(async () => {})
    grant(sentinel)
    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(sentinel.release).toHaveBeenCalled()
  })

  it("keeps the pill hidden when the browser has no such API", async () => {
    delete navigator.wakeLock
    await start()

    expect(pill().hidden).toBe(true)
  })

  it("keeps the pill hidden and says so when the browser refuses", async () => {
    navigator.wakeLock.request.mockRejectedValue(new DOMException("battery saver", "NotAllowedError"))
    const refused = vi.fn()
    document.addEventListener("wake-lock:refused", refused)

    await start()

    expect(pill().hidden).toBe(true)
    expect(refused).toHaveBeenCalled()
    document.removeEventListener("wake-lock:refused", refused)
  })
})
