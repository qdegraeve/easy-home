import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it } from "vitest"
import RecipeComposerController from "../../app/javascript/controllers/recipe_composer_controller"

describe("recipe composer controller", () => {
  let application

  const html = `
    <div data-controller="recipe-composer" data-recipe-composer-tab-value="text"
         data-recipe-composer-confirm-message-value="Remplacer la recette ?"
         data-recipe-composer-confirm-button-value="Remplacer">
      <button id="tab-text" data-recipe-composer-target="tab" data-tab="text" data-action="recipe-composer#show"
              data-recipe-composer-tab-param="text">Texte</button>
      <button id="tab-recipe" data-recipe-composer-target="tab" data-tab="recipe" data-action="recipe-composer#show"
              data-recipe-composer-tab-param="recipe">Recette</button>
      <section id="text-panel" data-recipe-composer-target="panel" data-panel="text">
        <form id="transcription" data-action="submit->recipe-composer#confirmReplacement"></form>
      </section>
      <section id="recipe-panel" data-recipe-composer-target="panel" data-panel="recipe">
        <div id="recipe-draft" data-recipe-composer-target="draft" data-transcribed="false">
          <input id="name" data-recipe-composer-target="field" value="">
          <textarea id="ingredients" data-recipe-composer-target="field"></textarea>
        </div>
      </section>
    </div>`

  const flush = () => new Promise((resolve) => setTimeout(resolve, 0))
  const hidden = (id) => document.getElementById(id).classList.contains("max-md:hidden")
  const selected = (id) => document.getElementById(id).getAttribute("aria-selected")

  beforeEach(async () => {
    document.body.innerHTML = html
    application = Application.start()
    application.register("recipe-composer", RecipeComposerController)
    await flush()
  })

  afterEach(() => {
    application.stop()
    document.body.innerHTML = ""
  })

  it("starts on the original text", () => {
    expect(selected("tab-text")).toBe("true")
    expect(selected("tab-recipe")).toBe("false")
    expect(hidden("text-panel")).toBe(false)
    expect(hidden("recipe-panel")).toBe(true)
  })

  it("shows the part of the tab chosen", async () => {
    document.getElementById("tab-recipe").click()
    await flush()

    expect(selected("tab-recipe")).toBe("true")
    expect(hidden("text-panel")).toBe(true)
    expect(hidden("recipe-panel")).toBe(false)
  })

  it("shows the recipe by itself when a transcription replaces the draft", async () => {
    const draft = document.getElementById("recipe-draft")
    const replacement = draft.cloneNode(true)
    replacement.dataset.transcribed = "true"
    draft.replaceWith(replacement)
    await flush()

    expect(selected("tab-recipe")).toBe("true")
    expect(hidden("recipe-panel")).toBe(false)
  })

  it("keeps the part shown when the draft is replaced by one that is not transcribed", async () => {
    const draft = document.getElementById("recipe-draft")
    draft.replaceWith(draft.cloneNode(true))
    await flush()

    expect(selected("tab-text")).toBe("true")
  })

  describe("confirmReplacement", () => {
    const submit = () => {
      const form = document.getElementById("transcription")
      form.dispatchEvent(new Event("submit", { bubbles: true, cancelable: true }))
      return form
    }

    it("asks nothing while the recipe is empty", () => {
      expect(submit().dataset.turboConfirm).toBeUndefined()
    })

    it("asks once a field holds something", () => {
      document.getElementById("ingredients").value = "3 oignons"

      const form = submit()

      expect(form.dataset.turboConfirm).toBe("Remplacer la recette ?")
      expect(form.dataset.confirmButton).toBe("Remplacer")
    })

    it("ignores a field that holds only spaces, and stops asking once emptied", () => {
      document.getElementById("name").value = "   "
      expect(submit().dataset.turboConfirm).toBeUndefined()

      document.getElementById("name").value = "Tarte"
      expect(submit().dataset.turboConfirm).toBe("Remplacer la recette ?")

      document.getElementById("name").value = ""
      expect(submit().dataset.turboConfirm).toBeUndefined()
    })
  })
})
