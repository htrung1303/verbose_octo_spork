# frozen_string_literal: true

FactoryBot.define do
  factory :company do
    sequence(:code) { |n| "company_#{n}" }
    name { Faker::Company.name }
  end
end
