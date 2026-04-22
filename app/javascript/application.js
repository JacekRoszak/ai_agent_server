import "@hotwired/turbo-rails"
import "controllers"
import * as bootstrap from "bootstrap"
import { initChat } from "chat"

// Inicjalizacja czatu po załadowaniu strony
document.addEventListener("turbo:load", () => {
  const messagesContainer = document.getElementById("messages")
  if (messagesContainer) {
    const conversationId = messagesContainer.dataset.conversationId
    initChat(conversationId)
  }

  // Renderuj istniejące wiadomości Markdown
  document.querySelectorAll(".markdown-content[data-raw-content]").forEach(el => {
    const raw = el.dataset.rawContent
    if (raw) {
      import("marked").then(({ marked }) => {
        el.innerHTML = marked.parse(raw)
      })
    }
  })
})
