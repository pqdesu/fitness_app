import { Controller } from "@hotwired/stimulus"
import { onBack } from "back_guard"

// While a rest timer runs (workout_sets/_rest_alert), asks before (owner, 2026-11-22):
// - adding a set to that exercise (its form carries data-rest-url; the running timer box, data-rest-running
//   and data-rest-started): save the rest until now on the set before (Stop), or no rest (throw it away)?
//   Then the set is added. A rest of 10 minutes or less
//   is just saved, without asking; only a longer one (probably forgotten) asks.
// - leaving the page by a link of the app, or by Back (back_guard.js): stop the rest (then leave),
//   or go back to the page?
// Closing the box cancels. It sits beside the paused-timer alert (timer_alert_controller.js):
// whichever asks first repeats the action, and the other then asks in turn, each only once.
export default class extends Controller {
  static targets = ["title", "detail", "primary", "secondary"]
  // The texts come from the page (workout_sets/_rest_alert), in the reader's language.
  static values = { saveTitle: String, saveDetail: String, savePrimary: String, saveSecondary: String, forgotRest: String, forgotCardio: String, forgotDetail: String, stopTimer: String, stay: String }

  connect() {
    this.click = this.click.bind(this)
    this.submit = this.submit.bind(this)
    this.page = location.pathname
    // On window, in the capture phase: before Turbo and the back button see the event.
    window.addEventListener("click", this.click, true)
    window.addEventListener("submit", this.submit, true)
    this.stopBack = onBack(() => this.back())
  }

  disconnect() {
    window.removeEventListener("click", this.click, true)
    window.removeEventListener("submit", this.submit, true)
    this.stopBack()
  }

  // Back (back_guard.js): the address is already the page before. Stop timer, then it goes there;
  // Stay or closing the box stays.
  back() {
    const running = this.running()
    if (running.length === 0 || location.pathname === this.page || this.element.classList.contains("show")) return null

    return this.ask(this.forgotText()).then(async (choice) => {
      if (choice !== "primary") return false

      await Promise.all(running.map((url) => this.send(url, "PATCH")))
      return true
    })
  }

  submit(event) {
    const form = event.target
    if (!form.dataset.restUrl) return
    // The timer box says whether it runs: Start and Stop redraw only that box, never this form.
    const timer = document.querySelector(`[data-rest-running="${form.dataset.restUrl}"]`)
    if (!timer) return

    const submitter = event.submitter
    const started = Date.parse(timer.dataset.restStarted)
    if (started && Date.now() - started <= 600_000) {
      event.preventDefault()
      event.stopImmediatePropagation()
      this.send(form.dataset.restUrl, "PATCH").then(() => form.requestSubmit(submitter))
      return
    }
    this.hold(event, {
      title: this.saveTitleValue,
      detail: this.saveDetailValue,
      primary: this.savePrimaryValue, secondary: this.saveSecondaryValue
    }, async (choice) => {
      await this.send(form.dataset.restUrl, choice === "primary" ? "PATCH" : "DELETE")
      form.requestSubmit(submitter)
    })
  }

  click(event) {
    const link = event.target.closest("a[href]")
    if (!link || !this.leaving(link)) return

    const running = this.running()
    if (running.length === 0) return

    this.hold(event, this.forgotText(), async (choice) => {
      if (choice !== "primary") return

      await Promise.all(running.map((url) => this.send(url, "PATCH")))
      link.click()
    })
  }

  running() {
    return [...document.querySelectorAll("[data-rest-running]")].map((element) => element.dataset.restRunning)
  }

  // A cardio exercise's timer says so (data-rest-name="cardio"); a rest does not need to.
  forgotText() {
    const cardio = document.querySelector("[data-rest-running]").dataset.restName === "cardio"
    return {
      title: cardio ? this.forgotCardioValue : this.forgotRestValue,
      detail: this.forgotDetailValue,
      primary: this.stopTimerValue, secondary: this.stayValue
    }
  }

  // The box's buttons
  choose({ params: { choice } }) {
    this.choice = choice
    window.bootstrap.Modal.getOrCreateInstance(this.element).hide()
  }

  hold(event, text, carryOn) {
    event.preventDefault()
    event.stopImmediatePropagation()
    this.ask(text).then((choice) => { if (choice) carryOn(choice) })
  }

  // Resolves with the button chosen, or null when the box was closed.
  ask(text) {
    this.titleTarget.textContent = text.title
    this.detailTarget.textContent = text.detail
    this.primaryTarget.textContent = text.primary
    this.secondaryTarget.textContent = text.secondary
    this.choice = null

    // Answered once the box has closed, so Turbo never caches the page with it open.
    return new Promise((resolve) => {
      this.element.addEventListener("hidden.bs.modal", () => resolve(this.choice), { once: true })
      window.bootstrap.Modal.getOrCreateInstance(this.element).show()
    })
  }

  // Stop (PATCH) or throw away (DELETE) the rest; its redirect is not followed. The page then
  // forgets that rest, so repeating the tap (here, or after the paused-timer alert asks) does not ask again.
  async send(url, method) {
    const token = document.querySelector("meta[name='csrf-token']")?.content
    await fetch(url, { method, headers: { "X-CSRF-Token": token }, redirect: "manual", credentials: "same-origin" })
    document.querySelectorAll(`[data-rest-url="${url}"]`).forEach((element) => delete element.dataset.restUrl)
    document.querySelectorAll(`[data-rest-running="${url}"]`).forEach((element) => delete element.dataset.restRunning)
  }

  leaving(link) {
    if (link.closest(".modal") || link.target === "_blank" || link.hasAttribute("data-bs-toggle")) return false

    const url = new URL(link.href, location.href)
    return url.origin === location.origin && !(url.pathname === location.pathname && url.hash)
  }
}
