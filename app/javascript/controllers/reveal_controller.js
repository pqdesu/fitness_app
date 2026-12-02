import { Controller } from "@hotwired/stimulus"

// Shows each panel only while the checked source radio holds the panel's value (data-reveal-value,
// or the controller's "when" value). Used for the equipment of a lift: "Free weights" -> which
// one, "Machine" -> its type, which machine and its brand. A "current" target, the folded row above
// the choice, then reads the picked one ("Machine", or "Not set" muted).
export default class extends Controller {
  static targets = ["source", "panel", "current"]
  static values = { when: String }

  connect() {
    this.toggle()
  }

  toggle(event) {
    const checked = this.sourceTargets.find((input) => input.checked)
    const value = checked?.value
    this.panelTargets.forEach((panel) => {
      const show = value === (panel.dataset.revealValue ?? this.whenValue)
      panel.hidden = !show
      // A hidden field is not submitted, so a stale value cannot be saved.
      panel.querySelectorAll("input").forEach((input) => { input.disabled = !show })
    })
    // Only on a pick: on load the row keeps the saved equipment's full name ("Dumbbell · Bench").
    if (event && checked && this.hasCurrentTarget) {
      this.currentTarget.textContent = this.element.querySelector(`label[for="${checked.id}"]`)?.textContent ?? ""
      this.currentTarget.classList.toggle("is-unset", checked.value === "")
    }
  }
}
