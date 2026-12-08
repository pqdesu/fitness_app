import { Turbo } from "@hotwired/turbo-rails"

// Every data-turbo-confirm opens the app's own box (shared/_confirm) instead of the browser's
// confirm(). The message is split at its first "?": the question is the title, the rest the
// detail ("Delete this split and its days?" / "Your logged workouts are kept."). The first word
// picks the icon and the button: Delete (trash, red), Remove (x, red), Stop (stop, blue), else "Yes" (blue).
//
// The answer is given only once the box has finished closing, so the page Turbo keeps in its
// cache (for the Back button) is never saved with the box still open.
const LOOKS = {
  Delete: { icon: "fa-trash-can", button: "btn-danger" },
  Excluir: { icon: "fa-trash-can", button: "btn-danger" },
  Remove: { icon: "fa-xmark", button: "btn-danger" },
  Remover: { icon: "fa-xmark", button: "btn-danger" },
  Stop: { icon: "fa-stop", button: "btn-primary" },
  Parar: { icon: "fa-stop", button: "btn-primary" },
  other: { icon: "fa-circle-question", button: "btn-primary" }
}

Turbo.config.forms.confirm = (message) => {
  const element = document.getElementById("confirm-modal")
  if (!element) return Promise.resolve(window.confirm(message))

  const cut = message.indexOf("?") + 1
  const title = cut > 0 ? message.slice(0, cut) : message
  const detail = cut > 0 ? message.slice(cut).trim() : ""
  const verb = message.split(" ")[0]

  element.querySelector("[data-confirm-title]").textContent = title
  const detailElement = element.querySelector("[data-confirm-detail]")
  detailElement.textContent = detail
  detailElement.hidden = detail === ""
  const accept = element.querySelector("[data-confirm-accept]")
  const look = LOOKS[verb] || LOOKS.other
  accept.textContent = LOOKS[verb] ? verb : element.dataset.confirmYes // the "Yes" is rendered by shared/_confirm, translated
  accept.className = `btn ${look.button}`
  const icon = element.querySelector("[data-confirm-icon]")
  icon.classList.toggle("is-neutral", look.button !== "btn-danger")
  icon.querySelector("i").className = `fa-solid ${look.icon}`

  const modal = window.bootstrap.Modal.getOrCreateInstance(element)
  // What was focused when the box opened (the × pressed), and a pop-up the box opens over ("Add exercises").
  const opener = document.activeElement
  const below = [...document.querySelectorAll(".modal.show")].find((other) => other !== element)
  // That pop-up's focus trap must stand aside while the box is open: left on, it pulls the focus back
  // to the pop-up as the box takes it, so Escape and Enter reach the pop-up instead of the box.
  // _focustrap is Bootstrap 5.3's own (private); its traps share one set of listeners on the document.
  const belowTrap = below && window.bootstrap.Modal.getInstance(below)?._focustrap
  belowTrap?.deactivate()

  return new Promise((resolve) => {
    let accepted = false
    const onAccept = () => { accepted = true; modal.hide() }

    accept.addEventListener("click", onAccept)
    // Bootstrap focuses the box itself, not a button, so a stray Enter deletes nothing.
    element.addEventListener("hidden.bs.modal", () => {
      accept.removeEventListener("click", onAccept)
      // The pop-up keeps the focus again, and it goes back where it was (the × pressed).
      if (below?.classList.contains("show")) belowTrap?.activate()
      if (opener?.isConnected) {
        opener.focus()
        // An item of a ⋯ menu is hidden once its menu closed: the ⋯ takes the focus instead.
        if (document.activeElement !== opener) opener.closest(".dropdown")?.querySelector("[data-bs-toggle=dropdown]")?.focus()
      }
      resolve(accepted)
    }, { once: true })

    modal.show()
  })
}
