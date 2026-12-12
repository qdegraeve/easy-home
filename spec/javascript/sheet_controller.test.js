import { Application } from "@hotwired/stimulus"
import { afterEach, beforeAll, beforeEach, describe, expect, it } from "vitest"

let SheetController

// A fake Android app on the other side of the bridge: it records the messages, and answers them as asked.
const app = {
  platform: "android",
  supportedComponents: ["sheet"],
  messages: [],
  supportsComponent(component) { return this.supportedComponents.includes(component) },
  receive(message) { this.messages.push(message) }
}

describe("the dialog over the page, in the Android app", () => {
  let application

  beforeAll(async () => {
    Object.defineProperty(window.navigator, "userAgent", {
      value: "Mozilla/5.0 Hotwire Native Android; bridge-components: [sheet]",
      configurable: true
    })
    SheetController = (await import("../../app/javascript/controllers/bridge/sheet_controller")).default
    window.HotwireNative.web.setAdapter(app)
  })

  beforeEach(async () => {
    app.messages = []
    document.body.innerHTML = `
      <dialog data-controller="bridge--sheet"
              data-action="modal:opened->bridge--sheet#opened close->bridge--sheet#closed"></dialog>`
    application = Application.start()
    application.register("bridge--sheet", SheetController)
    await new Promise((resolve) => setTimeout(resolve, 0))
  })

  afterEach(() => application.stop())

  const dialog = () => document.querySelector("dialog")

  it("closes on the back gesture of the phone while it is open", () => {
    let cancelled = false
    dialog().addEventListener("cancel", () => (cancelled = true))

    dialog().dispatchEvent(new CustomEvent("modal:opened"))
    const opened = app.messages.at(-1)
    expect(opened).toMatchObject({ component: "sheet", event: "opened" })

    window.HotwireNative.web.receive({ ...opened, data: {} })
    expect(cancelled).toBe(true)
  })

  it("lets the back gesture go once closed", () => {
    dialog().dispatchEvent(new Event("close"))

    expect(app.messages.at(-1)).toMatchObject({ component: "sheet", event: "closed" })
  })
})
