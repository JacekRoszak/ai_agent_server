require 'rails_helper'

RSpec.describe Message, type: :model do
  describe "associations" do
    it { should belong_to(:conversation) }
    it { should have_many(:attachments).dependent(:destroy) }
    it { should have_many(:tool_executions).dependent(:destroy) }
  end

  describe "validations" do
    it { should validate_presence_of(:role) }
    it { should validate_inclusion_of(:role).in_array(%w[user assistant system tool_call tool_result]) }
  end

  describe "after_create" do
    it "touches conversation updated_at" do
      conversation = create(:conversation)
      original_time = conversation.updated_at

      travel_to 1.minute.from_now do
        create(:message, conversation: conversation)
        expect(conversation.reload.updated_at).to be > original_time
      end
    end
  end
end
