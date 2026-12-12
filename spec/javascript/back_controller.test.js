import { Application } from "@hotwired/stimulus"
import { afterEach, beforeAll, beforeEach, describe, expect, it, vi } from "vitest"

let BackController

// A fake Android app on the other side of the bridge: it records the messages.
const app = {
  platform: "android",
  supportedComponents: ["back"],
  messages: [],
  supportsComponent(component) { return this.supportedComponents.includes(component) },
  receive(message) { this.messages.push(message) }
}

describe("the way back, in the Android app", () => {
  let application

  beforeAll(async () => {
    // The app announces its components in its user agent (Hotwire Native), read when the library loads.
    Object.defineProperty(window.navigator, "userAgent", {
      value: "Mozilla/5.0 Hotwire Native Android; bridge-components: [back]",
      configurable: true
    })
    BackController = (await import("../../app/javascript/controllers/bridge/back_controller")).default
    window.HotwireNative.web.setAdapter(app)
  })

  beforeEach(async () => {
    app.messages = []
    document.body.innerHTML =
      `<a href="/agenda?week=2026-12-07" data-controller="bridge--back" data-action="bridge--back#back">Retour</a>`
    application = Application.start()
    application.register("bridge--back", BackController)
    await new Promise((resolve) => setTimeout(resolve, 0))
  })

  afterEach(() => application.stop())

  const click = () => {
    const event = new MouseEvent("click", { bubbles: true, cancelable: true })
    document.querySelector("a").dispatchEvent(event)
    return event
  }

  it("asks the app to go back, instead of following the link", () => {
    expect(click().defaultPrevented).toBe(true)

    const message = app.messages.find(({ event }) => event === "back")
    expect(message.component).toBe("back")
    expect(message.data).toMatchObject({ path: "/agenda?week=2026-12-07" })
  })
})