# frozen_string_literal: true

FactoryBot.define do
  factory :sftp_destination do
    name { Faker::Company.name }
    host { Faker::Internet.domain_name }
    port { Faker::Number.between(from: 1, to: 65535) }
    username { Faker::Internet.username }
    active { true }
  end
end
