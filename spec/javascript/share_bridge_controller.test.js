import { Application } from "@hotwired/stimulus"
import { afterEach, beforeAll, beforeEach, describe, expect, it } from "vitest"

let ShareController

const app = {
  platform: "android",
  supportedComponents: ["share"],
  messages: [],
  supportsComponent(component) { return this.supportedComponents.includes(component) },
  receive(message) { this.messages.push(message) }
}

const html = `
  <section data-controller="bridge--share" data-bridge--share-title-value="Rougail">
    <pre data-bridge--share-target="text">Rougail (4 personnes)</pre>
    <button hidden data-bridge--share-target="shareButton" data-action="bridge--share#share">Partager</button>
  </section>`

// In the Android app, whose web view has no Web Share API: the app opens the share menu of Android.
describe("share bridge component", () => {
  let application

  beforeAll(async () => {
    Object.defineProperty(window.navigator, "userAgent", {
      value: "Mozilla/5.0 Hotwire Native Android; bridge-components: [share]",
      configurable: true
    })
    ShareController = (await import("../../app/javascript/controllers/bridge/share_controller")).default
  })

  beforeEach(() => {
    delete navigator.share
    app.messages = []
  })

  afterEach(() => application.stop())

  async function start() {
    document.body.innerHTML = html
    application = Application.start()
    application.register("bridge--share", ShareController)
    await new Promise((resolve) => setTimeout(resolve, 0))
  }

  it("shows Partager, and sends nothing before the tap", async () => {
    window.HotwireNative.web.setAdapter(app)
    await start()

    expect(document.querySelector("button").hidden).toBe(false)
    expect(app.messages).toEqual([])
  })

  it("sends the title and the text when tapped", async () => {
    window.HotwireNative.web.setAdapter(app)
    await start()

    document.querySelector("button").click()

    expect(app.messages.map((message) => [message.event, message.data.title, message.data.text]))
      .toEqual([["share", "Rougail", "Rougail (4 personnes)"]])
  })

  it("leaves the share to the browser when the web view has Web Share", async () => {
    navigator.share = () => {}
    window.HotwireNative.web.setAdapter(app)
    await start()

    expect(document.querySelector("button").hidden).toBe(true)
    document.querySelector("button").click()
    expect(app.messages).toEqual([])
  })
})
