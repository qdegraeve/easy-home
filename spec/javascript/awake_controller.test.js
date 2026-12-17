import { Application } from "@hotwired/stimulus"
import { afterEach, beforeAll, beforeEach, describe, expect, it } from "vitest"

let WakeLockController

// A fake Android app on the other side of the bridge: it records the messages and answers "keepOn".
const app = {
  platform: "android",
  supportedComponents: ["awake"],
  messages: [],
  supportsComponent(component) { return this.supportedComponents.includes(component) },
  receive(message) {
    this.messages.push(message)
    if (message.event === "keepOn") {
      setTimeout(() => window.HotwireNative.web.receive({ ...message, data: {} }), 0)
    }
  }
}

// In the Android app, with a web view that has no Screen Wake Lock API: the app keeps the screen on.
describe("awake bridge component, in the Android app", () => {
  let application

  beforeAll(async () => {
    Object.defineProperty(window.navigator, "userAgent", {
      value: "Mozilla/5.0 Hotwire Native Android; bridge-components: [awake]",
      configurable: true
    })
    WakeLockController = (await import("../../app/javascript/controllers/bridge/awake_controller")).default
    window.HotwireNative.web.setAdapter(app)
  })

  beforeEach(async () => {
    app.messages = []
    delete navigator.wakeLock
    document.body.innerHTML =
      `<header data-controller="bridge--awake" data-action="wake-lock:refused->bridge--awake#keepOn">
         <span hidden data-bridge--awake-target="pill">Écran allumé</span>
       </header>`
    application = Application.start()
    application.register("bridge--awake", WakeLockController)
    await new Promise((resolve) => setTimeout(resolve, 0))
  })

  afterEach(() => application.stop())

  it("asks the app to keep the screen on, and shows the pill once it does", async () => {
    expect(app.messages.map((message) => message.event)).toEqual(["keepOn"])
    expect(document.querySelector("span").hidden).toBe(true)

    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(document.querySelector("span").hidden).toBe(false)
  })

  it("waits when the web view has the API, unless the page says it refused", async () => {
    application.stop()
    app.messages = []
    Object.defineProperty(navigator, "wakeLock", { configurable: true, value: {} })
    const header = document.querySelector("header")
    application = Application.start()
    application.register("bridge--awake", WakeLockController)
    await new Promise((resolve) => setTimeout(resolve, 0))
    expect(app.messages).toEqual([])

    header.dispatchEvent(new Event("wake-lock:refused"))

    expect(app.messages.map((message) => message.event)).toEqual(["keepOn"])
    delete navigator.wakeLock
  })

  it("tells the app to let go when the page is left", async () => {
    document.body.innerHTML = ""
    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(app.messages.map((message) => message.event)).toContain("release")
  })
})
