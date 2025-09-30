# frozen_string_literal: true

class SampleJob < ApplicationJob
  queue_as :default

  def perform(*args)
    # Sample background job that logs a message
    Rails.logger.info "SampleJob executed with args: #{args}"

    # Simulate some work
    sleep(2)

    Rails.logger.info "SampleJob completed successfully"
  end
end
