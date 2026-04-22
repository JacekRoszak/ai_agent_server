require 'rails_helper'

RSpec.describe User, type: :model do
  describe "validations" do
    subject { create(:user) }

    it { should validate_presence_of(:email) }
    it { should validate_uniqueness_of(:email) }
    it { should validate_presence_of(:full_name) }
  end

  describe "associations" do
    it { should have_many(:user_roles).dependent(:destroy) }
    it { should have_many(:conversations).dependent(:destroy) }
  end

  describe "#has_role?" do
    let(:user) { create(:user) }

    it "returns true when user has the role" do
      user.user_roles.create!(role_name: "ai_server:user", granted_at: Time.current)
      expect(user.has_role?("ai_server:user")).to be true
    end

    it "returns false when user does not have the role" do
      expect(user.has_role?("ai_server:admin")).to be false
    end
  end

  describe "#sync_roles!" do
    let(:user) { create(:user) }

    it "replaces all roles with new ones" do
      user.user_roles.create!(role_name: "ai_server:user", granted_at: Time.current)
      user.sync_roles!(["ai_server:user", "ai_server:admin"])

      expect(user.ai_roles).to match_array(["ai_server:user", "ai_server:admin"])
    end

    it "removes old roles not in the new list" do
      user.user_roles.create!(role_name: "ai_server:old_role", granted_at: Time.current)
      user.sync_roles!(["ai_server:user"])

      expect(user.ai_roles).to eq(["ai_server:user"])
    end
  end
end
