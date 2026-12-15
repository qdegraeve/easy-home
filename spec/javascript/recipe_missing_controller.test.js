import { Application } from "@hotwired/stimulus"
import { afterEach, describe, expect, it } from "vitest"
import RecipeMissingController from "../../app/javascript/controllers/recipe_missing_controller"

describe("recipe missing controller", () => {
  let application

  afterEach(() => application.stop())

  async function start() {
    document.body.innerHTML = `
      <form data-controller="recipe-missing" data-recipe-missing-none-value="Ajouter aux courses"
            data-recipe-missing-one-value="Ajouter 1 manquant aux courses"
            data-recipe-missing-many-value="Ajouter {count} manquants aux courses">
        <input type="checkbox" data-recipe-missing-target="box" data-action="recipe-missing#update">
        <input type="checkbox" data-recipe-missing-target="box" data-action="recipe-missing#update">
        <input type="checkbox" data-recipe-missing-target="box" data-action="recipe-missing#update">
        <button type="submit" data-recipe-missing-target="submit">Ajouter aux courses</button>
      </form>`
    application = Application.start()
    application.register("recipe-missing", RecipeMissingController)
    await Promise.resolve()
    return [...document.querySelectorAll("input")]
  }

  function tick(box) {
    box.checked = !box.checked
    box.dispatchEvent(new Event("input", { bubbles: true }))
  }

  it("is disabled with nothing ticked, then counts the ticked boxes", async () => {
    const boxes = await start()
    const button = document.querySelector("button")

    expect(button.disabled).toBe(true)
    expect(button.textContent).toBe("Ajouter aux courses")

    tick(boxes[0])
    expect(button.disabled).toBe(false)
    expect(button.textContent).toBe("Ajouter 1 manquant aux courses")

    tick(boxes[2])
    expect(button.textContent).toBe("Ajouter 2 manquants aux courses")

    tick(boxes[0])
    tick(boxes[2])
    expect(button.disabled).toBe(true)
    expect(button.textContent).toBe("Ajouter aux courses")
  })

  it("reads boxes already ticked when it connects (a page restored by the browser)", async () => {
    document.body.innerHTML = `
      <form data-controller="recipe-missing" data-recipe-missing-none-value="Aucun"
            data-recipe-missing-one-value="Un" data-recipe-missing-many-value="{count} manquants">
        <input type="checkbox" checked data-recipe-missing-target="box">
        <input type="checkbox" checked data-recipe-missing-target="box">
        <button type="submit" data-recipe-missing-target="submit" disabled>Aucun</button>
      </form>`
    application = Application.start()
    application.register("recipe-missing", RecipeMissingController)
    await Promise.resolve()

    expect(document.querySelector("button").disabled).toBe(false)
    expect(document.querySelector("button").textContent).toBe("2 manquants")
  })
})
