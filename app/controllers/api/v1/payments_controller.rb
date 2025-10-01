# frozen_string_literal: true

class Api::V1::PaymentsController < ApplicationController
  def create
    form = V1::PaymentsIngestionForm.new(params: params)
    form.save!

    render json: { message: "Payment created" }, status: :created
  rescue Error::PaymentIngestionErrors::BaseError => e
    render json: { message: e.message, details: e.details }, status: :bad_request
  end
end
