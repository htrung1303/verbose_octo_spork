# frozen_string_literal: true

require "rails_helper"

RSpec.describe Employee, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:company) }
    it { is_expected.to have_one(:payment).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:code) }
    it { is_expected.to validate_presence_of(:bank_bsb) }
    it { is_expected.to validate_presence_of(:bank_account) }
    it { is_expected.to allow_value("123456").for(:bank_bsb) }
    it { is_expected.not_to allow_value("1234567").for(:bank_bsb) }
    it { is_expected.to allow_value("123456789").for(:bank_account) }
    it { is_expected.not_to allow_value("123").for(:bank_account) }
  end
end
