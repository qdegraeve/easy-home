import { Application } from "@hotwired/stimulus"
import { afterEach, beforeAll, describe, expect, it } from "vitest"

let AwakeController

const app = {
  platform: "android",
  supportedComponents: ["awake"],
  messages: [],
  supportsComponent(component) { return this.supportedComponents.includes(component) },
  receive(message) {
    this.messages.push(message)
    setTimeout(() => window.HotwireNative.web.receive({ ...message, data: {} }), 0)
  }
}

// A cold load of the page in the Android app: the page connects before the app announces its components.
describe("awake bridge component, before the app has announced itself", () => {
  let application

  beforeAll(async () => {
    Object.defineProperty(window.navigator, "userAgent", {
      value: "Mozilla/5.0 Hotwire Native Android; bridge-components: [awake]",
      configurable: true
    })
    AwakeController = (await import("../../app/javascript/controllers/bridge/awake_controller")).default
  })

  afterEach(() => application.stop())

  it("keeps the request and sends it once the app is there", async () => {
    document.body.innerHTML =
      `<header data-controller="bridge--awake"><span hidden data-bridge--awake-target="pill">Écran allumé</span></header>`
    application = Application.start()
    application.register("bridge--awake", AwakeController)
    await new Promise((resolve) => setTimeout(resolve, 0))
    expect(app.messages).toEqual([])

    window.HotwireNative.web.setAdapter(app)
    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(app.messages.map((message) => message.event)).toEqual(["keepOn"])
    expect(document.querySelector("span").hidden).toBe(false)
  })
})
