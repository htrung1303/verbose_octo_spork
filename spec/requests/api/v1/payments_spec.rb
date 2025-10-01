# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::PaymentsController", type: :request do
  describe "POST /api/v1/payments" do
    let(:payments_ingestion_form) { instance_double(V1::PaymentsIngestionForm) }
    let(:params) do
      {
        company_id: "COMP001",
        payments: [{ employee_id: "EMP001", bank_bsb: "123456", bank_account: "987654321", amount_cents: 100000, currency: "AUD", pay_date: Date.current.to_s }],
      }
    end

    before do
      allow(V1::PaymentsIngestionForm).to receive(:new).and_return(payments_ingestion_form)
      allow(payments_ingestion_form).to receive(:save!).and_return(true)
    end

    context "when the form saves successfully" do
      it "returns a 201 status code" do
        post api_v1_payments_path, params: params
        expect(response).to have_http_status(:created)
      end
    end

    context "when the form does not save successfully" do
      let(:detail_error) do
        [
          {
            employee_id: "EMP001",
            errors: [
              "Pay date must be greater than or equal to 2025-10-01",
              "Amount cents must be greater than 0",
              "Bank bsb must be exactly 6 digits",
            ],
          },
        ]
      end

      before do
        allow(payments_ingestion_form).to receive(:save!).and_raise(Error::PaymentIngestionErrors::ImportFailedError.new(detail_error))
      end

      it "returns a 400 status code" do
        post api_v1_payments_path, params: params
        expect(response).to have_http_status(:bad_request)
        expect(JSON.parse(response.body)["message"]).to eq("Failed to import payments")

        expected_failed_instances = [
          {
            "employee_id" => "EMP001",
            "errors" => [
              "Pay date must be greater than or equal to 2025-10-01",
              "Amount cents must be greater than 0",
              "Bank bsb must be exactly 6 digits",
            ],
          },
        ]
        expect(JSON.parse(response.body)["details"]["failed_instances"]).to eq(expected_failed_instances)
      end
    end
  end
end
