import { Application } from "@hotwired/stimulus"
import { afterEach, describe, expect, it, vi } from "vitest"
import PhotoPickerController from "../../app/javascript/controllers/photo_picker_controller"

// The shrinking itself is tested in photo_shrinker.test.js.
vi.mock("../../app/javascript/lib/photo_shrinker", () => ({ shrink: vi.fn(async (file) => file) }))

describe("photo picker controller", () => {
  let application

  const mount = async (send = true) => {
    document.body.innerHTML = `
      <form data-controller="photo-picker" data-photo-picker-send-value="${send}"
            data-photo-picker-sending-value="Sending" data-photo-picker-failed-value="Not sent">
        <div data-photo-picker-target="status" hidden><span data-photo-picker-target="message"></span></div>
        <input type="file" data-photo-picker-target="input" data-action="photo-picker#chosen">
        <button type="button" data-photo-picker-target="button" data-action="photo-picker#choose">Photo</button>
        <span data-photo-picker-target="name"></span>
      </form>`
    application = Application.start()
    application.register("photo-picker", PhotoPickerController)
    await Promise.resolve()
  }

  const form = () => document.querySelector("form")
  const input = () => document.querySelector("input")
  const button = () => document.querySelector("button")
  const status = () => document.querySelector("[data-photo-picker-target=status]")
  const photo = () => new File([ "x" ], "ficus.jpg", { type: "image/jpeg" })

  const choose = async (file) => {
    Object.defineProperty(input(), "files", { value: file ? [ file ] : [], configurable: true })
    input().dispatchEvent(new Event("input")) // the default event of an input for Stimulus
    await new Promise((resolve) => setTimeout(resolve)) // the shrinking is asynchronous
  }

  const submitEnd = (detail) => form().dispatchEvent(new CustomEvent("turbo:submit-end", { detail }))

  afterEach(() => application.stop())

  it("opens the file chooser from the button", async () => {
    await mount()
    const opened = vi.fn()
    input().addEventListener("click", opened)

    button().click()
    expect(opened).toHaveBeenCalledOnce()
  })

  it("sends the chosen photo at once, says so, and disables the button against a second send", async () => {
    await mount()
    form().requestSubmit = vi.fn()

    await choose(photo())
    expect(form().requestSubmit).toHaveBeenCalledOnce()
    expect(button().disabled).toBe(true)
    expect(status().hidden).toBe(false)
    expect(status().textContent).toBe("Sending")
  })

  it("empties the field once the photo is sent, so that the same one can be chosen again", async () => {
    await mount()
    form().requestSubmit = vi.fn()
    form().reset = vi.fn()
    await choose(photo())

    submitEnd({ success: true })
    expect(form().reset).toHaveBeenCalledOnce()
  })

  it("says when the photo did not arrive (no answer at all), and gives the button back", async () => {
    await mount()
    form().requestSubmit = vi.fn()
    await choose(photo())

    submitEnd({ success: false })
    expect(status().textContent).toBe("Not sent")
    expect(status().dataset.state).toBe("error")
    expect(button().disabled).toBe(false)
  })

  it("leaves a refusal of the server to the page it answers with", async () => {
    await mount()
    form().requestSubmit = vi.fn()
    await choose(photo())

    submitEnd({ success: false, fetchResponse: { statusCode: 422 } })
    expect(status().textContent).toBe("Sending")
  })

  it("sends nothing when the chooser is closed without a photo", async () => {
    await mount()
    form().requestSubmit = vi.fn()

    await choose(null)
    expect(form().requestSubmit).not.toHaveBeenCalled()
    expect(button().disabled).toBe(false)
    expect(status().hidden).toBe(true)
  })

  it("in a form, shows the name of the chosen file and leaves the sending to the form", async () => {
    await mount(false)
    form().requestSubmit = vi.fn()

    await choose(photo())
    expect(document.querySelector("span[data-photo-picker-target=name]").textContent).toBe("ficus.jpg")
    expect(form().requestSubmit).not.toHaveBeenCalled()
    expect(button().disabled).toBe(false)
  })

  it("in a form, says the photo is on its way once the form is sent", async () => {
    await mount(false)
    await choose(photo())

    form().dispatchEvent(new CustomEvent("turbo:submit-start"))
    expect(status().textContent).toBe("Sending")
  })
  it("in a form that stays on the page (a comment), empties it once sent, the photo included", async () => {
    await mount(false)
    await choose(photo())
    form().reset = vi.fn()

    submitEnd({ success: true })
    expect(form().reset).toHaveBeenCalledOnce()
    expect(document.querySelector("span[data-photo-picker-target=name]").textContent).toBe("")
  })

  it("in a form refused by the server, keeps what was typed and chosen", async () => {
    await mount(false)
    await choose(photo())
    form().reset = vi.fn()

    submitEnd({ success: false, fetchResponse: { statusCode: 422 } })
    expect(form().reset).not.toHaveBeenCalled()
  })
})