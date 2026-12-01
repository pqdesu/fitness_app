// The phone's tab bar (shared/_bottom_nav) lights the tapped tab at once, rather than when the new
// page arrives, so a tap answers straight away. The page that arrives has the same tab lit.
let litAtLoad = null // the tab the server lit (or none), put back before Turbo saves the page for Back

function light(tab) {
  for (const item of document.querySelectorAll(".bottom-nav-item")) {
    item.classList.toggle("active", item === tab)
    if (item === tab) item.setAttribute("aria-current", "page")
    else item.removeAttribute("aria-current")
  }
}

document.addEventListener("turbo:load", () => {
  litAtLoad = document.querySelector(".bottom-nav-item.active")
})

document.addEventListener("turbo:click", ({ target }) => {
  const tab = target.closest(".bottom-nav-item")
  if (tab) light(tab)
})

document.addEventListener("turbo:before-cache", () => light(litAtLoad))
