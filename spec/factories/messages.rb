FactoryBot.define do
  factory :message do
    conversation
    role { "user" }
    content { Faker::Lorem.paragraph }
    token_count { Faker::Number.between(from: 10, to: 500) }
  end
end
