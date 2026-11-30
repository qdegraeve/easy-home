import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import RhythmPreviewController, { previewQuery } from "../../app/javascript/controllers/rhythm_preview_controller"

describe("rhythm preview controller", () => {
  let application

  const mount = async () => {
    document.body.innerHTML = `
      <form data-controller="rhythm-preview" data-rhythm-preview-url-value="/rhythm_preview"
            data-action="change->rhythm-preview#update input->rhythm-preview#update">
        <input name="task[title]" value="Piscine">
        <input type="radio" name="task[recurrence_type]" value="fixed" checked>
        <input name="task[interval]" value="1">
        <input type="hidden" name="task[weekdays][]" value="">
        <input type="checkbox" name="task[weekdays][]" value="1" checked>
        <input type="checkbox" name="task[weekdays][]" value="3">
        <turbo-frame id="rhythm_preview" data-rhythm-preview-target="frame"></turbo-frame>
      </form>`
    application = Application.start()
    application.register("rhythm-preview", RhythmPreviewController)
    await Promise.resolve()
  }

  const frame = () => document.querySelector("turbo-frame")
  const fire = (selector, type) => document.querySelector(selector).dispatchEvent(new Event(type, { bubbles: true }))

  beforeEach(() => vi.useFakeTimers())
  afterEach(() => {
    application.stop()
    vi.useRealTimers()
  })

  it("sends the rhythm fields only, the checked days included", async () => {
    await mount()

    expect(decodeURIComponent(previewQuery(document.querySelector("form")))).toBe(
      "task[recurrence_type]=fixed&task[interval]=1&task[weekdays][]=&task[weekdays][]=1"
    )
  })

  it("loads the preview at once on a change, after a pause while typing", async () => {
    await mount()

    fire("input[value='3']", "change")
    vi.runAllTimers()
    expect(frame().src).toContain("/rhythm_preview?")

    frame().src = undefined
    fire("input[name='task[interval]']", "input")
    vi.advanceTimersByTime(100)
    expect(frame().src).toBeUndefined()
    vi.advanceTimersByTime(300)
    expect(frame().src).toContain("task%5Binterval%5D=1")
  })

  it("keeps the task edited carried by the URL", async () => {
    await mount()
    document.querySelector("form").dataset.rhythmPreviewUrlValue = "/rhythm_preview?task_id=7"

    fire("input[value='3']", "change")
    vi.runAllTimers()

    expect(frame().src).toMatch(/^\/rhythm_preview\?task_id=7&task%5Brecurrence_type%5D=fixed/)
  })

  it("ignores the other fields", async () => {
    await mount()

    fire("input[name='task[title]']", "input")
    vi.runAllTimers()

    expect(frame().src).toBeUndefined()
  })
})