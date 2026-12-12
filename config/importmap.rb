# Pin npm packages by running ./bin/importmap

pin "application"
pin "time_zone"
pin "confirm_dialog"
pin "back_trail"
pin "back_guard"
pin "bottom_nav"
pin "row_moves"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin "bootstrap", to: "bootstrap.min.js", preload: true
pin "@popperjs/core", to: "popper.js", preload: true
pin "sortablejs" # @1.15.7
