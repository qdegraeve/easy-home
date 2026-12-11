import { afterEach, beforeEach, describe, expect, it } from "vitest"
import { Application } from "@hotwired/stimulus"
import ThemeController from "../../app/javascript/controllers/theme_controller"

describe("theme controller", () => {
  let application

  const choice = (value) => document.querySelector(`input[value=${value}]`)

  beforeEach(async () => {
    document.documentElement.dataset.theme = "night"
    document.body.innerHTML = `
      <fieldset data-controller="theme" data-action="change->theme#choose">
        <input type="radio" name="theme" value="day" data-theme-target="choice" checked>
        <input type="radio" name="theme" value="night" data-theme-target="choice">
      </fieldset>`
    application = Application.start()
    application.register("theme", ThemeController)
    await Promise.resolve()
  })

  afterEach(() => {
    application.stop()
    document.cookie = "theme=; path=/; max-age=0"
    delete document.documentElement.dataset.theme
  })

  it("shows the theme of the page, not that of a page from the cache", () => {
    expect(choice("night").checked).toBe(true)
    expect(choice("day").checked).toBe(false)
  })

  it("applies the choice and keeps it in the cookie", () => {
    choice("day").click()

    expect(document.documentElement.dataset.theme).toBe("day")
    expect(document.cookie).toContain("theme=day")
  })
})