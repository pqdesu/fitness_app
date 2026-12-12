// After a move made with the keyboard (ActionsMenuHelper#row_moves), the page comes back with the
// focus on the same row's moves, so the next Tab or Enter carries on from that row instead of the top
// of the page. Only these buttons store it, so a drag never brings the hidden group into view.
const KEY = "rowMovesFocus"

// turbo:submit-start, not submit: it fires once a confirm was accepted and the request really goes.
document.addEventListener("turbo:submit-start", (event) => {
  const group = event.target.closest(".row-moves")
  if (!group) return
  const label = event.detail.formSubmission.submitter?.textContent.trim()
  sessionStorage.setItem(KEY, JSON.stringify({ name: group.getAttribute("aria-label"), label }))
})

// The row is found by its group's name ("Move Squat"): an exercise is in a list once, and a row
// taken out of the workout or added to it is found in its new card. The same button if it is still
// there (Move up again), else the first of the group.
function restore() {
  const saved = sessionStorage.getItem(KEY)
  if (!saved) return
  sessionStorage.removeItem(KEY)
  const { name, label } = JSON.parse(saved)
  const group = [...document.querySelectorAll(".row-moves")].find((element) => element.getAttribute("aria-label") === name)
  if (!group) return
  const buttons = [...group.querySelectorAll("button")]
  ;(buttons.find((button) => button.textContent.trim() === label) || buttons[0])?.focus()
}

document.addEventListener("turbo:load", restore)
document.addEventListener("turbo:morph", restore)

// A row moved again keeps .just-moved through the morph, so its highlight would not run again: taking
// the class off and putting it back after a reflow starts the animation over.
document.addEventListener("turbo:morph", () => {
  document.querySelectorAll(".just-moved").forEach((row) => {
    row.classList.remove("just-moved")
    void row.offsetWidth
    row.classList.add("just-moved")
  })
})
