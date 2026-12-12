// Back inside the app (the browser's Back, Android's back button, a swipe back) is a history move:
// the address is already on the page before, and Turbo's popstate listener then draws that page.
// This listener is added before Turbo's (application.js imports this first; listeners on window run
// in the order they were added), so a leave alert (rest_alert_controller.js, timer_alert_controller.js)
// can hold the move while its box asks (owner, 2026-12-09):
// - leave: the move is handed to Turbo again, as a popstate with the same state (Turbo reads
//   event.state and location, which already point at the page before; turbo-rails 2.0.23);
// - stay: history.forward() puts the address back on this page, and that popstate is kept from Turbo.
// Closing the tab or reloading does not ask.
const askers = new Set()
let passing = false
let returning = false

// ask() returns null to let Back through, or a promise resolving true to leave (after doing what
// the box said) or false to stay. Returns the function that removes it.
export function onBack(ask) {
  askers.add(ask)
  return () => askers.delete(ask)
}

window.addEventListener("popstate", (event) => {
  if (passing) return
  if (returning) {
    returning = false
    event.stopImmediatePropagation()
    return
  }

  for (const ask of askers) {
    const answer = ask()
    if (!answer) continue

    event.stopImmediatePropagation()
    answer.then((leave) => {
      if (!leave) {
        returning = true
        history.forward()
        return
      }

      passing = true
      try {
        window.dispatchEvent(new PopStateEvent("popstate", { state: event.state }))
      } finally {
        passing = false
      }
    })
    return
  }
})
