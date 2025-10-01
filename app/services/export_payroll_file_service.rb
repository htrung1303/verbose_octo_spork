# frozen_string_literal: true

class ExportPayrollFileService
  include Error::ExportErrors

  def initialize(path = "uploads/payroll", time = Date.current, sftp_export: true)
    @path = path
    @time = time.is_a?(String) ? Date.parse(time) : time
    @sftp_export = sftp_export
  end

  def perform
    payment_to_process = fetch_pending_payments
    raise DataError, "No payment data found" if payment_to_process.empty?

    processing_payment_ids = payment_to_process.map(&:id)
    processing_payments_count = Payment.where(id: processing_payment_ids).update_all(status: :processing)
    return if processing_payments_count == 0

    begin
      payroll_file = generate_payroll_file(payment_to_process)
      file_path = "#{@path}/Payroll_#{@time.strftime("%Y%m%d")}.txt"
      stfp_destination = fetch_sftp_destination!
      export_file = ExportFile.new(sftp_destination: stfp_destination, file_path: file_path, file_size: payroll_file.size)

      if @sftp_export
        sftp_export_service = SftpExportService.new(stfp_destination.host, stfp_destination.port, stfp_destination.username)
        sftp_export_service.perform!(payroll_file.path, file_path)
      else
        write_local_file!(payroll_file, file_path)
      end

      export_file.save!
      Payment.where(id: processing_payment_ids).update_all(status: :exported, export_file_id: export_file.id)
    rescue => e
      handle_error(e, processing_payment_ids)
    end
  end

  private

    def generate_payroll_file(payment_data)
      file = Tempfile.create(["Payroll", ".txt"])

      payment_data.each do |payment|
        line = [
          payment.company.code,
          payment.employee_id,
          payment.bank_bsb,
          payment.bank_account,
          payment.amount_cents,
          payment.currency,
          payment.pay_date,
        ].join(",")

        file.puts(line)
      end

      file.rewind
      file
    end

    def fetch_sftp_destination!
      destination = SftpDestination.find_by(active: true)
      raise ConfigurationError, "No active SFTP destination configured" unless destination
      destination
    end

    def write_local_file!(payroll_file, file_path)
      FileUtils.mkdir_p(File.dirname(file_path))
      File.write(file_path, payroll_file.read)
    rescue Errno::EACCES => e
      raise PermissionError, "Cannot write to local file: #{e.message}"
    rescue Errno::ENOSPC => e
      raise TemporaryFileSystemError, "No space left on device: #{e.message}"
    rescue => e
      raise ConfigurationError, "Failed to write local file: #{e.message}"
    end

    def fetch_pending_payments
      Payment.includes(:company)
             .where(status: :pending, pay_date: ..@time)
             .order(:company_id, :pay_date)
             .to_a
    end

    def handle_error(error, processing_payment_ids)
      Payment.where(id: processing_payment_ids).update_all(status: :pending)

      case error
      when PermanentError
        Rails.logger.error("Permanent error in payroll export: #{error.message}")
      when RetryableError
        Rails.logger.warn("Retryable error in payroll export: #{error.message}")
      else
        Rails.logger.error("Unknown error in payroll export: #{error.class} - #{error.message}")
      end

      raise error
    end
end
