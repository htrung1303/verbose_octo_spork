# frozen_string_literal: true

require "rails_helper"

RSpec.describe Payment, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:employee) }
    it { is_expected.to belong_to(:export_file) }
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:status).with_values({ pending: 0, exported: 1, failed: 2 }) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:pay_date) }
    it { is_expected.to validate_presence_of(:currency) }
    it { is_expected.to validate_presence_of(:amount_cents) }
    it { is_expected.to validate_numericality_of(:amount_cents).is_greater_than(0) }
  end
end
