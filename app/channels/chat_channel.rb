# ActionCable channel do streamowania odpowiedzi Claude w real-time.
# User subskrybuje kanał konwersacji, a ChatResponseJob broadcastuje tokeny.
#
# Frontend łączy się: ChatChannel.subscribed({ conversation_id: 123 })
# Backend broadcastuje: ActionCable.server.broadcast("chat_123", { type: "text", data: "..." })
class ChatChannel < ApplicationCable::Channel
  def subscribed
    conversation = Conversation.find(params[:conversation_id])

    # Sprawdzenie czy user ma dostęp do tej konwersacji
    if conversation.user_id == current_user&.id
      stream_from "chat_#{conversation.id}"
    else
      reject
    end
  rescue ActiveRecord::RecordNotFound
    reject
  end

  def unsubscribed
    # Cleanup jeśli potrzebny
  end
end
