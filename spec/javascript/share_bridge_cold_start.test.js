import { Application } from "@hotwired/stimulus"
import { afterEach, beforeAll, describe, expect, it } from "vitest"

let ShareController

const app = {
  platform: "android",
  supportedComponents: ["share"],
  messages: [],
  supportsComponent(component) { return this.supportedComponents.includes(component) },
  receive(message) { this.messages.push(message) }
}

// A cold load of the page in the Android app: the page connects, and is tapped, before the app announces its components.
describe("share bridge component, before the app has announced itself", () => {
  let application

  beforeAll(async () => {
    Object.defineProperty(window.navigator, "userAgent", {
      value: "Mozilla/5.0 Hotwire Native Android; bridge-components: [share]",
      configurable: true
    })
    ShareController = (await import("../../app/javascript/controllers/bridge/share_controller")).default
  })

  afterEach(() => application.stop())

  it("keeps the tap and sends it once the app is there", async () => {
    document.body.innerHTML = `
      <section data-controller="bridge--share" data-bridge--share-title-value="Rougail">
        <pre data-bridge--share-target="text">Rougail (4 personnes)</pre>
        <button hidden data-bridge--share-target="shareButton" data-action="bridge--share#share">Partager</button>
      </section>`
    application = Application.start()
    application.register("bridge--share", ShareController)
    await new Promise((resolve) => setTimeout(resolve, 0))
    expect(document.querySelector("button").hidden).toBe(false)

    document.querySelector("button").click()
    expect(app.messages).toEqual([])

    window.HotwireNative.web.setAdapter(app)
    await new Promise((resolve) => setTimeout(resolve, 0))

    expect(app.messages.map((message) => message.event)).toEqual(["share"])
  })
})
