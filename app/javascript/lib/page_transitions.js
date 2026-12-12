// The movement from a page to the next (View Transitions): the poster touched grows into its page while the others fold
// into the rail, and back; inside a section, the tile touched becomes the photo or the drawing of its sheet. Turbo's
// own View Transitions are not used: they play on every refresh too, and nothing can be tapped while they do.
//
// Only what moves gets a name, just before it moves: everything is read from data-section (the posters of the wall, the
// entries of the rail), data-page-section (the page), data-tile, data-hero and data-aside (the column beside a sheet,
// which stays still). The animations are in
// application.tailwind.css, by html[data-transition]: "section" (from a section, or the wall, to another) or "page".
// Not in the Android app, whose screens are moved by the phone itself.

const RENDER_TIMEOUT = 1500

let currentPath = window.location.pathname
let running = null

export function startPageTransitions() {
  document.addEventListener("turbo:before-render", beforeRender)
  // The photo viewer changes the address without a visit.
  document.addEventListener("turbo:before-visit", () => (currentPath = window.location.pathname))
  document.addEventListener("turbo:load", () => (currentPath = window.location.pathname))
}

// What moves between two pages, null for nothing.
export function transitionKind(from, to, fromPath, toPath) {
  // A panel over the page (the day of the agenda), shown or closed at the same address.
  if (fromPath === toPath) {
    const panels = [from, to].map((body) => Boolean(body.querySelector("[data-transition-panel]")))
    return panels[0] === panels[1] ? null : "panel"
  }

  const sections = [from, to].map((body) => pageOf(body)?.dataset.pageSection)
  return sections[0] && sections[1] && sections[0] !== sections[1] ? "section" : "page"
}

function beforeRender(event) {
  // The page itself right after its cached copy: it waits for the end of the movement.
  if (running) {
    event.preventDefault()
    running.finally(() => event.detail.resume())
    return
  }

  const { newBody, resume } = event.detail
  keepAsideScroll()
  const toPath = window.location.pathname
  const kind = animated() && transitionKind(document.body, newBody, currentPath, toPath)
  const fromPath = currentPath
  currentPath = toPath
  if (!kind) return

  event.preventDefault()
  try {
    play(kind, fromPath, toPath, newBody, resume)
  } catch (error) {
    // Never a page stuck for want of a movement.
    resume()
    throw error
  }
}

function play(kind, fromPath, toPath, newBody, resume) {
  const html = document.documentElement
  const fromSection = pageOf(document.body)?.dataset.pageSection
  const hero = kind === "page" && heroOf(document.body, fromPath, toPath) && heroOf(newBody, toPath, fromPath, "in")
  html.dataset.transition = kind
  html.dataset.transitionBack = html.dataset.turboVisitDirection === "back" || isAbove(toPath, fromPath)
  forget(document.body)
  nameAll(document.body, kind, "out", hero && [fromPath, toPath])

  const transition = document.startViewTransition(async () => {
    const rendered = turboRendered()
    resume()
    await rendered
    forget(document.body)
    nameAll(document.body, kind, "in", hero && [toPath, fromPath])
    if (kind === "section") classify(document.body.querySelector(`[data-section="${fromSection}"]`), "closing")
  })
  // Skipped (the window is hidden, or resized): the page is there anyway.
  transition.ready.catch(() => {})
  running = transition.finished.catch(() => {}).then(() => {
    running = null
    delete html.dataset.transition
    delete html.dataset.transitionBack
    forget(document.body)
  })
}

function animated() {
  return Boolean(document.startViewTransition) &&
    !navigator.userAgent.includes("Hotwire Native") &&
    !window.matchMedia("(prefers-reduced-motion: reduce)").matches
}

// The column beside a sheet stays where it was scrolled, from a plant to the next.
function keepAsideScroll() {
  const scrollTop = document.querySelector("[data-aside]")?.scrollTop
  if (!scrollTop) return

  document.addEventListener("turbo:render", () => {
    const aside = document.querySelector("[data-aside]")
    if (aside) aside.scrollTop = scrollTop
  }, { once: true })
}

// Once the new page is in place, scrolled where it should be.
function turboRendered() {
  return new Promise((resolve) => {
    document.addEventListener("turbo:render", () => setTimeout(resolve), { once: true })
    setTimeout(resolve, RENDER_TIMEOUT)
  })
}

function nameAll(body, kind, side, heroPaths) {
  if (kind === "section") nameSections(body, side)
  if (kind === "page") {
    name(body.querySelector("[data-rail]"), "rail")
    name(body.querySelector("[data-aside]"), "aside")
    if (heroPaths) name(heroOf(body, ...heroPaths, side), "hero")
  }
}

function nameSections(body, side) {
  body.querySelectorAll("[data-section]").forEach((element) => name(element, `section-${element.dataset.section}`))
  const page = pageOf(body)
  // The wall is nothing but its posters; a page is its content, over a sheet in the ink of its section.
  if (page.dataset.pageSection === "wall") return

  name(page, `page-${side}`)
  const entry = body.querySelector(`[data-section="${page.dataset.pageSection}"]`)
  if (entry) entry.style.viewTransitionName = "none"
  const sheet = document.createElement("div")
  sheet.className = "page-sheet"
  sheet.dataset.ink = page.dataset.pageInk
  sheet.dataset.turboTemporary = ""
  name(sheet, `section-${page.dataset.pageSection}`)
  classify(sheet, "opening")
  body.append(sheet)
}

function forget(body) {
  body.querySelectorAll(".page-sheet").forEach((sheet) => sheet.remove())
  body.querySelectorAll('[style*="view-transition-name"]').forEach((element) => {
    element.style.viewTransitionName = ""
    element.style.viewTransitionClass = ""
  })
}

function name(element, value) {
  if (element) element.style.viewTransitionName = value
}

// Above the others, while it grows into its page or goes back to its place.
function classify(element, value) {
  if (element) element.style.viewTransitionClass = value
}

function pageOf(body) {
  return body.querySelector("[data-page-section]")
}

// What a page shares with the one at other: the tile or the photo leading there, or else its own hero (a page with
// several, the photo viewer, has one by address). The column beside a sheet (data-aside) is only where a movement
// starts: the plant touched there becomes the photo of its sheet, never the one left.
export function heroOf(body, path, other, side = "out") {
  const links = [...body.querySelectorAll("main a[href]")].filter((a) => side === "out" || !a.closest("[data-aside]"))
  const link = links.find((a) => pathOf(a) === other && tileOf(a))
  return (link && tileOf(link)) || body.querySelector(`[data-hero="${path}"], [data-hero=""]`)
}

// Not a.pathname: the links of a page not shown yet have none.
function pathOf(link) {
  return link.getAttribute("href").split(/[?#]/)[0]
}

function tileOf(link) {
  return link.querySelector("[data-tile], img") || link.closest("[data-row]")?.querySelector("[data-tile]")
}

// /plants is above /plants/3, itself above /plants/3/edit.
function isAbove(path, other) {
  return other.startsWith(path === "/" ? path : `${path}/`)
}
