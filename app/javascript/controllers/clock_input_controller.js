import { Controller } from "@hotwired/stimulus"

// A rest typed as a clock in a set's Edit (owner, 2026-12-02): "03:00". A phone's number keypad has no
// colon, so only digits are kept and they fill in from the right, as on a timer: 3, 0, 0 reads 03:00.
export default class extends Controller {
  format() {
    const digits = this.element.value.replace(/\D/g, "").replace(/^0+/, "").slice(-4)
    if (digits === "") {
      this.element.value = ""
      return
    }
    const padded = digits.padStart(4, "0")
    this.element.value = `${padded.slice(0, 2)}:${padded.slice(2)}`
  }
}
