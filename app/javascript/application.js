// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
// First: its Back listener must be added before Turbo's (back_guard.js).
import "back_guard"
import { Turbo } from "@hotwired/turbo-rails"
import "controllers"
import "@popperjs/core"
import "bootstrap"
import "time_zone"
import "confirm_dialog"
import "back_trail"
import "bottom_nav"
import "row_moves"

// The loading bar after 100 ms, not Turbo's 500: a link waits for its page (no-preview in the
// layout), and a tap must show it was taken while a phone's request is on its way.
Turbo.config.drive.progressBarDelay = 100
