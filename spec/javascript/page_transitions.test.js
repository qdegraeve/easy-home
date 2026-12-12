import { describe, expect, it } from "vitest"
import { heroOf, transitionKind } from "../../app/javascript/lib/page_transitions"

const page = (section, content = "") => {
  const body = document.createElement("body")
  body.innerHTML = section ? `<div data-page-section="${section}">${content}</div>` : content
  return body
}

describe("the movement between two pages", () => {
  it("takes the posters from the wall or a section to another", () => {
    expect(transitionKind(page("wall"), page("plants"), "/", "/plants")).toBe("section")
    expect(transitionKind(page("plants"), page("agenda"), "/plants", "/agenda")).toBe("section")
    expect(transitionKind(page("plants"), page("wall"), "/plants", "/")).toBe("section")
  })

  it("slides from a page to another of its section, and from the sign-in, which has none", () => {
    expect(transitionKind(page("plants"), page("plants"), "/plants", "/plants/3")).toBe("page")
    expect(transitionKind(page(null), page("wall"), "/session/new", "/")).toBe("page")
  })

  it("moves nothing when a page is refreshed in place", () => {
    expect(transitionKind(page("shopping"), page("shopping"), "/shopping_items", "/shopping_items")).toBeNull()
  })

  it("slides the panel shown or closed over a page, not from one to the next", () => {
    const panel = page("agenda", "<section data-transition-panel></section>")

    expect(transitionKind(page("agenda"), panel, "/agenda", "/agenda")).toBe("panel")
    expect(transitionKind(panel, page("agenda"), "/agenda", "/agenda")).toBe("panel")
    expect(transitionKind(panel, panel, "/agenda", "/agenda")).toBeNull()
  })

  it("grows the plant touched in the column into the photo of its sheet, not into the one left", () => {
    const sheet = (id, other) => page("plants", `<main>
      <aside data-aside><a href="/plants/${other}"><img id="thumb-${other}"></a></aside>
      <div data-hero id="hero-${id}"></div>
    </main>`)

    expect(heroOf(sheet(3, 5), "/plants/3", "/plants/5").id).toBe("thumb-5")
    expect(heroOf(sheet(5, 3), "/plants/5", "/plants/3", "in").id).toBe("hero-5")
  })
})