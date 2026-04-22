FactoryBot.define do
  factory :conversation do
    user
    title { Faker::Lorem.sentence(word_count: 4) }
  end
end
