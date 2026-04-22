// Chat — obsługa wysyłania wiadomości, ActionCable streaming, markdown rendering.
// Główna logika frontendowa portalu AI.
import { createConsumer } from "@rails/actioncable"
import { marked } from "marked"

const consumer = createConsumer()
let currentSubscription = null
let streamingText = ""

// Konfiguracja marked.js — bezpieczne renderowanie Markdown
marked.setOptions({
  breaks: true,
  gfm: true
})

export function initChat(conversationId) {
  setupMessageForm(conversationId)
  setupAutoResize()
  setupFileInput()
  subscribeToChannel(conversationId)
  scrollToBottom()
}

// === ActionCable — subskrypcja kanału konwersacji ===
function subscribeToChannel(conversationId) {
  // Odsubskrybuj poprzedni kanał (jeśli był)
  if (currentSubscription) {
    currentSubscription.unsubscribe()
  }

  currentSubscription = consumer.subscriptions.create(
    { channel: "ChatChannel", conversation_id: conversationId },
    {
      received(data) {
        handleStreamEvent(data, conversationId)
      }
    }
  )
}

// === Obsługa eventów streaming z ActionCable ===
function handleStreamEvent(data, conversationId) {
  const streamingEl = document.getElementById("streaming-response")
  const contentEl = document.getElementById("streaming-content")
  const sendButton = document.getElementById("send-button")

  switch (data.type) {
    case "text":
      // Nowy token tekstu — dopisz do streaming area
      streamingEl.style.display = "block"
      streamingText += data.data
      contentEl.innerHTML = marked.parse(streamingText)
      scrollToBottom()
      break

    case "tool_use":
      // Claude wywołuje narzędzie — pokaż indicator
      streamingEl.style.display = "block"
      const toolIndicator = document.createElement("div")
      toolIndicator.className = "tool-use-indicator my-2"
      toolIndicator.textContent = `Korzystam z narzędzia: ${data.data.name}...`
      contentEl.appendChild(toolIndicator)
      scrollToBottom()
      break

    case "title_update":
      // Aktualizacja tytułu konwersacji
      const titleEl = document.getElementById("conversation-title")
      if (titleEl) titleEl.textContent = data.data
      break

    case "error":
      // Błąd — pokaż komunikat
      streamingEl.style.display = "block"
      contentEl.innerHTML = `<div class="text-danger">${data.data}</div>`
      enableInput(sendButton)
      break

    case "done":
      // Odpowiedź zakończona — przenieś streaming do stałych wiadomości
      if (streamingText) {
        addAssistantMessage(streamingText)
      }
      // Reset streaming
      streamingText = ""
      streamingEl.style.display = "none"
      contentEl.innerHTML = ""
      enableInput(sendButton)
      scrollToBottom()
      break
  }
}

// === Formularz wysyłania wiadomości ===
function setupMessageForm(conversationId) {
  const form = document.getElementById("message-form")
  if (!form) return

  form.addEventListener("submit", async (e) => {
    e.preventDefault()

    const input = document.getElementById("message-input")
    const content = input.value.trim()
    const sendButton = document.getElementById("send-button")
    const fileInput = document.getElementById("file-input")

    if (!content && (!fileInput.files || fileInput.files.length === 0)) return

    // Dodaj wiadomość usera do UI
    if (content) {
      addUserMessage(content)
    }

    // Pokaż typing indicator
    showTypingIndicator()

    // Wyłącz input na czas odpowiedzi
    disableInput(sendButton)

    // Wyślij request
    const formData = new FormData()
    formData.append("content", content)

    // Załączniki
    if (fileInput.files) {
      for (const file of fileInput.files) {
        formData.append("attachments[]", file)
      }
    }

    try {
      const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content
      await fetch(form.action, {
        method: "POST",
        body: formData,
        headers: {
          "X-CSRF-Token": csrfToken
        }
      })
    } catch (error) {
      console.error("Błąd wysyłania:", error)
      enableInput(sendButton)
    }

    // Reset formularza
    input.value = ""
    input.style.height = "44px"
    fileInput.value = ""
  })

  // Enter wysyła, Shift+Enter nowa linia
  const input = document.getElementById("message-input")
  input.addEventListener("keydown", (e) => {
    if (e.key === "Enter" && !e.shiftKey) {
      e.preventDefault()
      form.dispatchEvent(new Event("submit"))
    }
  })
}

// === Helper: dodaj wiadomość usera do UI ===
function addUserMessage(content) {
  const container = document.getElementById("messages")
  const div = document.createElement("div")
  div.className = "mb-3"
  div.innerHTML = `
    <div class="d-flex justify-content-end">
      <div class="px-3 py-2" style="background-color: #1f2937; border-radius: 12px; max-width: 70%; color: #e5e7eb;">
        ${escapeHtml(content)}
      </div>
    </div>
  `
  container.appendChild(div)
  scrollToBottom()
}

// === Helper: dodaj odpowiedź Claude do UI ===
function addAssistantMessage(markdownContent) {
  const container = document.getElementById("messages")
  const div = document.createElement("div")
  div.className = "mb-3"
  div.innerHTML = `
    <div class="d-flex justify-content-start">
      <div class="px-3 py-2 assistant-message" style="background-color: #111827; border-radius: 12px; max-width: 80%; color: #e5e7eb; border: 1px solid #1f2937;">
        <div class="markdown-content">${marked.parse(markdownContent)}</div>
      </div>
    </div>
  `
  container.appendChild(div)
}

// === Typing indicator ===
function showTypingIndicator() {
  const streamingEl = document.getElementById("streaming-response")
  const contentEl = document.getElementById("streaming-content")
  streamingEl.style.display = "block"
  contentEl.innerHTML = `
    <div class="typing-indicator">
      <span></span><span></span><span></span>
    </div>
  `
}

// === Auto-resize textarea ===
function setupAutoResize() {
  const textarea = document.getElementById("message-input")
  if (!textarea) return

  textarea.addEventListener("input", () => {
    textarea.style.height = "44px"
    textarea.style.height = Math.min(textarea.scrollHeight, 200) + "px"
  })
}

// === File input — pokaż nazwy wybranych plików ===
function setupFileInput() {
  const fileInput = document.getElementById("file-input")
  if (!fileInput) return

  fileInput.addEventListener("change", () => {
    // Opcjonalnie: pokaż badge z liczbą plików
    const label = fileInput.closest("label")
    if (fileInput.files.length > 0) {
      label.textContent = `${fileInput.files.length}`
      label.style.backgroundColor = "#ed1b2d"
      label.style.color = "#fff"
      label.style.borderColor = "#ed1b2d"
    } else {
      label.textContent = "+"
      label.style.backgroundColor = ""
      label.style.color = ""
      label.style.borderColor = ""
    }
    // Re-append hidden input (label.textContent clears it)
    label.appendChild(fileInput)
  })
}

// === Utility ===
function scrollToBottom() {
  const container = document.getElementById("messages")
  if (container) {
    container.scrollTop = container.scrollHeight
  }
}

function disableInput(button) {
  const input = document.getElementById("message-input")
  input.disabled = true
  button.disabled = true
  button.textContent = "..."
}

function enableInput(button) {
  const input = document.getElementById("message-input")
  input.disabled = false
  button.disabled = false
  button.textContent = "Wyślij"
  input.focus()
}

function escapeHtml(text) {
  const div = document.createElement("div")
  div.textContent = text
  return div.innerHTML
}
