FactoryBot.define do
  factory :user do
    email { Faker::Internet.email }
    full_name { Faker::Name.name }
    helpdesk_user_id { Faker::Number.number(digits: 4) }
    active { true }
    last_login_at { Time.current }
  end
end
