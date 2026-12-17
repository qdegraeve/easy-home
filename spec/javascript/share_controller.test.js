import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import ShareController from "../../app/javascript/controllers/share_controller"

describe("share controller", () => {
  let application

  const html = `
    <section data-controller="share" data-share-title-value="Rougail" data-share-copied-value="Texte copié"
             data-share-copy-failed-value="Copie impossible">
      <pre data-share-target="text">Rougail (4 personnes)\n\n- 400 g de riz</pre>
      <button hidden data-share-target="shareButton" data-action="share#share">Partager</button>
      <button data-action="share#copy">Copier le texte</button>
      <p hidden role="status" data-share-target="status"></p>
    </section>`

  const flush = () => new Promise((resolve) => setTimeout(resolve, 0))

  async function start() {
    document.body.innerHTML = html
    application = Application.start()
    application.register("share", ShareController)
    await flush()
  }

  const shareButton = () => document.querySelector("button")
  const copyButton = () => document.querySelectorAll("button")[1]
  const status = () => document.querySelector("[role=status]")

  const setClipboard = (value) => Object.defineProperty(navigator, "clipboard", { value, configurable: true })

  beforeEach(() => {
    delete navigator.share
    setClipboard(undefined)
    document.execCommand = vi.fn(() => true)
  })

  afterEach(() => application.stop())

  it("shows Partager where the browser can share, and shares the text only when tapped", async () => {
    navigator.share = vi.fn(async () => {})
    await start()

    expect(shareButton().hidden).toBe(false)
    expect(navigator.share).not.toHaveBeenCalled()

    shareButton().click()
    await flush()

    expect(navigator.share).toHaveBeenCalledWith({ title: "Rougail", text: "Rougail (4 personnes)\n\n- 400 g de riz" })
  })

  it("hides Partager where the browser cannot share", async () => {
    await start()

    expect(shareButton().hidden).toBe(true)
  })

  it("stays silent when the person closes the share menu", async () => {
    navigator.share = vi.fn(async () => { throw new DOMException("closed", "AbortError") })
    await start()

    shareButton().click()
    await flush()

    expect(status().hidden).toBe(true)
  })

  it("copies the text and says so", async () => {
    setClipboard({ writeText: vi.fn(async () => {}) })
    await start()

    copyButton().click()
    await flush()

    expect(navigator.clipboard.writeText).toHaveBeenCalledWith("Rougail (4 personnes)\n\n- 400 g de riz")
    expect(status().hidden).toBe(false)
    expect(status().textContent).toBe("Texte copié")
  })

  it("falls back to the selection when the Clipboard API is missing or refuses", async () => {
    setClipboard({ writeText: vi.fn(async () => { throw new Error("denied") }) })
    await start()

    copyButton().click()
    await flush()

    expect(document.execCommand).toHaveBeenCalledWith("copy")
    expect(status().textContent).toBe("Texte copié")
  })

  it("says it could not copy when nothing works", async () => {
    document.execCommand = vi.fn(() => false)
    await start()

    copyButton().click()
    await flush()

    expect(status().textContent).toBe("Copie impossible")
  })
})
