require 'rails_helper'

RSpec.describe Conversation, type: :model do
  describe "associations" do
    it { should belong_to(:user) }
    it { should have_many(:messages).dependent(:destroy) }
  end

  describe "#total_tokens" do
    it "sums token_count from all messages" do
      conversation = create(:conversation)
      create(:message, conversation: conversation, token_count: 100)
      create(:message, conversation: conversation, token_count: 200)

      expect(conversation.total_tokens).to eq(300)
    end
  end

  describe "#long?" do
    it "returns true when total tokens exceed 100_000" do
      conversation = create(:conversation)
      create(:message, conversation: conversation, token_count: 100_001)

      expect(conversation.long?).to be true
    end

    it "returns false for short conversations" do
      conversation = create(:conversation)
      create(:message, conversation: conversation, token_count: 500)

      expect(conversation.long?).to be false
    end
  end
end
