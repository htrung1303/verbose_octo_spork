# frozen_string_literal: true

class Api::V1::PaymentsController < ApplicationController
  def create
    render json: { message: "Payment created" }
  end
end
