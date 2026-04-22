# Kontroler konwersacji (wątków czatu).
# Każdy user widzi tylko swoje konwersacje.
# Lista konwersacji w sidebarze, chat w głównym panelu.
class ConversationsController < ApplicationController
  before_action :set_conversation, only: [:show, :destroy]

  # GET /conversations
  # Jeśli nie ma żadnej konwersacji — tworzy nową
  def index
    @conversations = current_user.conversations.recent
    if @conversations.any?
      redirect_to conversation_path(@conversations.first)
    else
      conversation = current_user.conversations.create!(title: "Nowa rozmowa")
      redirect_to conversation_path(conversation)
    end
  end

  # GET /conversations/:id
  def show
    @conversations = current_user.conversations.recent
    @messages = @conversation.messages.chronological
  end

  # POST /conversations
  def create
    conversation = current_user.conversations.create!(title: "Nowa rozmowa")
    redirect_to conversation_path(conversation)
  end

  # DELETE /conversations/:id
  def destroy
    @conversation.destroy
    redirect_to conversations_path, notice: "Konwersacja usunięta."
  end

  private

  def set_conversation
    @conversation = current_user.conversations.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to conversations_path, alert: "Konwersacja nie znaleziona."
  end
end
