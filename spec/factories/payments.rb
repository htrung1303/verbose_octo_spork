# frozen_string_literal: true

FactoryBot.define do
  factory :payment do
    company
    employee_id { Faker::Alphanumeric.alphanumeric(number: 10) }
    bank_bsb { Faker::Number.number(digits: 6) }
    bank_account { Faker::Number.number(digits: [6, 9].sample) }
    amount_cents { Faker::Number.between(from: 1, to: 1000000) }
    currency { "AUD" }
    pay_date { Faker::Date.between(from: Date.today, to: Date.today + 1.month) }

    trait :skip_validation do
      to_create { |instance| instance.save(validate: false) }
    end
  end
end
