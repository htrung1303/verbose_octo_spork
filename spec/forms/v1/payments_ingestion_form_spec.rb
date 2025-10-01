# frozen_string_literal: true

require "rails_helper"

RSpec.describe V1::PaymentsIngestionForm, type: :form do
  let(:form) { described_class.new(params: params) }
  let(:company) { create(:company) }
  let(:payment_attributes) do
    {
      employee_id: "EMP001", bank_bsb: "123456", bank_account: "987654321", amount_cents: 100000, currency: "AUD", pay_date: Date.current.to_s,
    }
  end
  let(:params) do
    ActionController::Parameters.new({
      company_id: company.code,
      payments: [payment_attributes],
    })
  end

  describe "save!" do
    context "when the company does not exist" do
      let(:params) do
        ActionController::Parameters.new({
          company_id: "INVALID",
          payments: [payment_attributes],
        })
      end

      it "raises CompanyNotFoundError error" do
        expect { form.save! }.to raise_error(Error::PaymentIngestionErrors::CompanyNotFoundError)
      end
    end

    context "when the company exists" do
      context "with the list payments has duplicate employee ids" do
        before do
          params[:payments] << { employee_id: payment_attributes[:employee_id], bank_bsb: "654321", bank_account: "123456789", amount_cents: 100000, currency: "AUD", pay_date: "2025-01-01" }
        end

        it "raises DuplicateEmployeeIdError error" do
          expect { form.save! }.to raise_error(Error::PaymentIngestionErrors::DuplicateEmployeeIdError)
        end
      end

      context "with the list payments has existing payment for the same employee" do
        before do
          create(:payment, company: company, employee_id: payment_attributes[:employee_id])
        end

        it "raises ExistingPaymentsError error" do
          expect { form.save! }.to raise_error(Error::PaymentIngestionErrors::ExistingPaymentsError)
        end
      end

      context "with the list payment does not have duplicated or existed payments" do
        context "without valid data" do
          let(:payment_attributes) do
            {
              employee_id: "EMP001", bank_bsb: "123ab", bank_account: "987654321abc", amount_cents: 0, currency: "USD", pay_date: "2024-01-01",
            }
          end

          it "raises ImportFailedError error" do
            expect { form.save! }.to raise_error(Error::PaymentIngestionErrors::ImportFailedError)
          end
        end

        context "with valid data" do
          it "saves the payments" do
            expect { form.save! }.to change(Payment, :count).by(1)
          end
        end
      end
    end
  end
end
