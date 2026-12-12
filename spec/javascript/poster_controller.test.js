import { Application } from "@hotwired/stimulus"
import { afterEach, beforeAll, beforeEach, describe, expect, it } from "vitest"

let PosterController

// A fake Android app on the other side of the bridge: it records the messages.
const app = {
  platform: "android",
  supportedComponents: ["poster"],
  messages: [],
  supportsComponent(component) { return this.supportedComponents.includes(component) },
  receive(message) { this.messages.push(message) }
}

describe("a poster of the wall, in the Android app", () => {
  let application

  beforeAll(async () => {
    Object.defineProperty(window.navigator, "userAgent", {
      value: "Mozilla/5.0 Hotwire Native Android; bridge-components: [poster]",
      configurable: true
    })
    PosterController = (await import("../../app/javascript/controllers/bridge/poster_controller")).default
    window.HotwireNative.web.setAdapter(app)
  })

  beforeEach(async () => {
    app.messages = []
    document.body.innerHTML = `
      <div data-controller="bridge--poster" data-action="click->bridge--poster#open" data-page-section="wall">
        <section data-section="plants" style="background-color: rgb(53, 199, 9)">
          <div><button>C'est fait</button></div>
          <a href="/plants"></a>
        </section>
      </div>`
    application = Application.start()
    application.register("bridge--poster", PosterController)
    await new Promise((resolve) => setTimeout(resolve, 0))
  })

  afterEach(() => application.stop())

  it("says that the page is shown, with where its posters are", () => {
    expect(app.messages).toMatchObject([{ event: "shown", data: { posters: { plants: { left: 0, top: 0 } } } }])
  })

  it("grows from its place, in its ink", () => {
    document.querySelector("a").click()

    expect(app.messages.at(-1)).toMatchObject({ event: "open", data: { left: 0, top: 0, color: "#35c709" } })
  })

  it("stays in place for what is tapped on it", () => {
    document.querySelector("button").click()

    expect(app.messages.map((message) => message.event)).toEqual(["shown"])
  })
})

describe("the way to the wall in the banner of a section, in the Android app", () => {
  let application

  beforeEach(async () => {
    app.messages = []
    document.body.innerHTML = `
      <div data-controller="bridge--poster" data-action="click->bridge--poster#open" data-page-section="plants">
        <header data-ink="green" style="background-color: rgb(53, 199, 9)"><a href="/">Le mur</a></header>
        <a href="/plants/3">Monstera</a>
        <nav><a href="/" id="rail-wall">Le mur</a></nav>
      </div>`
    application = Application.start()
    application.register("bridge--poster", PosterController)
    await new Promise((resolve) => setTimeout(resolve, 0))
  })

  afterEach(() => application.stop())

  it("folds the page back into its poster, in its ink", () => {
    document.querySelector("header a").click()

    expect(app.messages.at(-1)).toMatchObject({ event: "close", data: { section: "plants", color: "#35c709" } })
  })

  it("folds nothing for a link inside the section, nor for a way to the wall outside the banner", () => {
    document.querySelector("a[href='/plants/3']").click()
    document.querySelector("#rail-wall").click()

    expect(app.messages).toMatchObject([{ event: "shown", data: { posters: {} } }])
  })
})