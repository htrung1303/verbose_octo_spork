# frozen_string_literal: true

class ExportPayrollJob < ApplicationJob
  include Error::ExportErrors

  queue_as :default

  retry_on RetryableError,
           wait: :exponentially_longer,
           attempts: 5

  discard_on PermanentError

  def perform
    Rails.logger.info "ExportPayrollJob executed #{Time.current}"

    ExportPayrollFileService.new.perform

    Rails.logger.info "ExportPayrollJob completed successfully #{Time.current}"
  end
end
