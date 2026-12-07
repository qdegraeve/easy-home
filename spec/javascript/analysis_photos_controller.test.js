import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import AnalysisPhotosController from "../../app/javascript/controllers/analysis_photos_controller"

// The shrinking itself is tested in photo_shrinker.test.js.
vi.mock("../../app/javascript/lib/photo_shrinker", () => ({ shrink: vi.fn(async (file) => file) }))

describe("analysis photos controller", () => {
  let application

  const mount = async (checked = 1) => {
    const boxes = [ 1, 2, 3 ].map((index) => `
      <li><input type="checkbox" name="photo_ids[]" ${index <= checked ? "checked" : ""}
                 data-analysis-photos-target="checkbox" data-action="analysis-photos#refresh"></li>`).join("")
    document.body.innerHTML = `
      <form>
        <fieldset data-controller="analysis-photos" data-analysis-photos-max-value="3">
          <ul>
            <li>
              <input type="file" id="new_photos" name="new_photos[]" data-analysis-photos-target="input"
                     data-action="analysis-photos#chosen">
              <button type="button" data-analysis-photos-target="button"
                      data-action="analysis-photos#choose:prevent">Prendre une photo</button>
              <p data-analysis-photos-target="full" hidden>3 au maximum</p>
            </li>
            <template data-analysis-photos-target="template">
              <li data-analysis-photos-target="preview">
                <img alt="Photo prise"><button type="button" data-action="analysis-photos#remove">Retirer</button>
              </li>
            </template>
            ${boxes}
          </ul>
        </fieldset>
      </form>`
    application = Application.start()
    application.register("analysis-photos", AnalysisPhotosController)
    await Promise.resolve()
  }

  const input = () => document.getElementById("new_photos")
  const button = () => document.querySelector("[data-analysis-photos-target=button]")
  const full = () => document.querySelector("[data-analysis-photos-target=full]")
  const previews = () => document.querySelectorAll("li[data-analysis-photos-target=preview]")
  const photo = (name) => new File([ "x" ], name, { type: "image/jpeg" })
  const tick = () => new Promise((resolve) => setTimeout(resolve))

  const take = async (file) => {
    Object.defineProperty(input(), "files", { value: file ? [ file ] : [], configurable: true })
    input().dispatchEvent(new Event("input")) // the default event of an input for Stimulus
    await tick() // the shrinking is asynchronous, the target callbacks too
  }

  beforeEach(() => {
    URL.createObjectURL = vi.fn((file) => `blob:${file.name}`)
    URL.revokeObjectURL = vi.fn()
  })

  afterEach(() => application.stop())

  it("opens the file chooser from the button", async () => {
    await mount()
    const opened = vi.fn()
    input().addEventListener("click", opened)

    button().click()
    expect(opened).toHaveBeenCalledOnce()
  })

  it("previews each photo taken, the newest first, each keeping its own file field in the form", async () => {
    await mount(0)

    await take(photo("first.jpg"))
    await take(photo("second.jpg"))

    expect([ ...previews() ].map((preview) => preview.querySelector("img").src)).toEqual([ "blob:second.jpg",
                                                                                             "blob:first.jpg" ])
    const fields = [ ...previews() ].map((preview) => preview.querySelector("input[type=file]"))
    expect(fields.map((field) => field.files[0].name)).toEqual([ "second.jpg", "first.jpg" ])
    expect(fields.every((field) => field.name === "new_photos[]" && !field.id && !field.dataset.action)).toBe(true)
    // A fresh empty field waits for the next photo, under the label.
    expect(input().files).toHaveLength(0)
    expect(input().dataset.analysisPhotosTarget).toBe("input")
  })

  it("does nothing when the chooser is closed without a photo", async () => {
    await mount()

    await take(null)
    expect(previews()).toHaveLength(0)
  })

  it("disables the button once the analysis is full, checked photos included, and enables it again", async () => {
    await mount(1)
    expect(button().disabled).toBe(false)

    await take(photo("first.jpg"))
    expect(button().disabled).toBe(false)
    await take(photo("second.jpg"))
    expect(button().disabled).toBe(true)
    expect(full().hidden).toBe(false)

    previews()[0].querySelector("button").click()
    await tick()
    expect(previews()).toHaveLength(1)
    expect(URL.revokeObjectURL).toHaveBeenCalledWith("blob:second.jpg")
    expect(button().disabled).toBe(false)
    expect(full().hidden).toBe(true)

    const box = document.querySelectorAll("input[type=checkbox]")[1]
    box.checked = true
    box.dispatchEvent(new Event("input"))
    expect(button().disabled).toBe(true)
  })

  it("disables the unchecked photos once the analysis is full, never the checked ones", async () => {
    await mount(1)
    const boxes = () => [ ...document.querySelectorAll("input[type=checkbox]") ]

    await take(photo("first.jpg"))
    await take(photo("second.jpg"))
    expect(boxes().map((box) => box.disabled)).toEqual([ false, true, true ])

    previews()[0].querySelector("button").click()
    await tick()
    expect(boxes().map((box) => box.disabled)).toEqual([ false, false, false ])
  })
})
