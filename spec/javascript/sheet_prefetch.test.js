import { describe, expect, it } from "vitest"
import { startSheetPrefetchGuard, switchesHousehold } from "../../app/javascript/lib/sheet_prefetch"

describe("the sheets never prefetched", () => {
  it("recognizes the sheet of a task, a plant or an equipment, with or without a tab", () => {
    expect(switchesHousehold("/tasks/12")).toBe(true)
    expect(switchesHousehold("/plants/3?tab=history")).toBe(true)
    expect(switchesHousehold("http://localhost:3000/equipment/7")).toBe(true)
  })

  it("leaves the other pages prefetchable", () => {
    expect(switchesHousehold("/plants")).toBe(false)
    expect(switchesHousehold("/tasks/12/edit")).toBe(false)
    expect(switchesHousehold("/recipes/4")).toBe(false)
  })

  it("cancels the prefetch of a link to a sheet only", () => {
    startSheetPrefetchGuard()
    const prefetch = (href) => {
      const link = document.createElement("a")
      link.href = href
      document.body.append(link)
      return link.dispatchEvent(new CustomEvent("turbo:before-prefetch", { bubbles: true, cancelable: true }))
    }

    expect(prefetch("/tasks/12")).toBe(false)
    expect(prefetch("/agenda")).toBe(true)
  })
})
