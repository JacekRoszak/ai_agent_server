# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin "bootstrap", to: "bootstrap.bundle.min.js"
pin "chat"
pin "@rails/actioncable", to: "actioncable.esm.js"
pin "marked", to: "https://cdn.jsdelivr.net/npm/marked@15.0.7/lib/marked.esm.js"
pin "highlight.js", to: "https://cdn.jsdelivr.net/gh/nicolo-ribaudo/tc39-proposal-markup@main/packages/highlight.js/es/index.js"
