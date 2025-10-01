# frozen_string_literal: true

require "rails_helper"

RSpec.describe Payment, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:company) }
    it { is_expected.to belong_to(:export_file).optional }
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:status).with_values({ pending: 0, processing: 1, exported: 2 }) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:pay_date) }
    it { is_expected.to validate_presence_of(:currency) }
    it { is_expected.to validate_inclusion_of(:currency).in_array(["AUD"]) }
    it { is_expected.to validate_presence_of(:amount_cents) }
    it { is_expected.to validate_numericality_of(:amount_cents).is_greater_than(0) }
    it { is_expected.to validate_presence_of(:employee_id) }
    it { is_expected.to validate_presence_of(:bank_bsb) }
    it { is_expected.to validate_presence_of(:bank_account) }
  end

  describe "pay_date validation" do
    let(:company) { create(:company) }
    let(:valid_attributes) do
      {
        company: company,
        employee_id: "EMP001",
        currency: "AUD",
        amount_cents: 100000,
        bank_bsb: "123456",
        bank_account: "987654321",
      }
    end

    context "when pay_date is today" do
      it "is valid" do
        payment = described_class.new(valid_attributes.merge(pay_date: Date.current))
        expect(payment).to be_valid
      end
    end

    context "when pay_date is in the future" do
      it "is valid" do
        payment = described_class.new(valid_attributes.merge(pay_date: 1.week.from_now.to_date))
        expect(payment).to be_valid
      end
    end

    context "when pay_date is in the past" do
      it "is invalid" do
        payment = described_class.new(valid_attributes.merge(pay_date: 1.day.ago.to_date))
        expect(payment).not_to be_valid
        expect(payment.errors[:pay_date]).to include("must be greater than or equal to #{Date.current}")
      end
    end

    context "when pay_date is yesterday" do
      it "is invalid" do
        payment = described_class.new(valid_attributes.merge(pay_date: Date.yesterday))
        expect(payment).not_to be_valid
        expect(payment.errors[:pay_date]).to be_present
      end
    end

    context "when pay_date is from API string format" do
      it "accepts valid future date string" do
        future_date = 1.week.from_now.strftime("%Y-%m-%d")
        payment = described_class.new(valid_attributes.merge(pay_date: future_date))
        expect(payment).to be_valid
      end

      it "rejects past date string" do
        past_date = 1.week.ago.strftime("%Y-%m-%d")
        payment = described_class.new(valid_attributes.merge(pay_date: past_date))
        expect(payment).not_to be_valid
      end
    end
  end

  describe "bank validations" do
    describe "bank_bsb format" do
      it { is_expected.to allow_value("123456").for(:bank_bsb) }
      it { is_expected.not_to allow_value("12345").for(:bank_bsb) }
      it { is_expected.not_to allow_value("12345a").for(:bank_bsb) }
    end

    describe "bank_account format" do
      it { is_expected.to allow_value("123456").for(:bank_account) }
      it { is_expected.to allow_value("123456789").for(:bank_account) }
      it { is_expected.not_to allow_value("12345").for(:bank_account) }
    end
  end

  describe "scopes" do
    let(:company) { create(:company) }
    let(:payment1) { create(:payment, company: company, employee_id: "EMP001") }
    let(:payment2) { create(:payment, company: company, employee_id: "EMP002") }

    describe ".for_company" do
      it "returns payments for specific company" do
        expect(described_class.for_company(company)).to include(payment1, payment2)
      end
    end
  end
end
