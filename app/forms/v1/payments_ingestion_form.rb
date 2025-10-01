# frozen_string_literal: true

class V1::PaymentsIngestionForm
  include ActiveModel::Model
  include ActiveModel::Attributes

  ATTRIBUTES = [
    :company_id,
    payments: [
      :employee_id,
      :bank_bsb,
      :bank_account,
      :amount_cents,
      :currency,
      :pay_date,
    ],
  ]

  attribute :params
  attribute :failed_instances, default: -> { [] }
  attribute :seen_employee_ids, default: -> { Set.new }

  def save!
    company = Company.find_by(code: payments_params[:company_id])
    raise Error::PaymentIngestionErrors::CompanyNotFoundError.new(payments_params[:company_id]) if company.blank?

    payment_data = payments_params[:payments]

    validate_no_duplicate_employee_ids!(payment_data)
    validate_no_existing_payments!(company)

    list_payments = payment_data.map do |payment_attrs|
      Payment.new(payment_attrs.merge(company: company))
    end

    res = Payment.import list_payments, all_or_none: true
    if res.failed_instances.present?
      detail_error = handle_failed_instances(res.failed_instances)
      raise Error::PaymentIngestionErrors::ImportFailedError.new(detail_error)
    end

    true
  end

  private

    def payments_params
      params.except(:payment).permit(ATTRIBUTES)
    end

    def validate_no_duplicate_employee_ids!(payment_data)
      payment_data.each do |payment_datum|
        raise Error::PaymentIngestionErrors::DuplicateEmployeeIdError.new(payment_datum[:employee_id]) if seen_employee_ids.include?(payment_datum[:employee_id])

        seen_employee_ids.add(payment_datum[:employee_id])
      end
    end

    def validate_no_existing_payments!(company)
      employee_ids = seen_employee_ids.to_a
      employee_ids_has_payment = Payment.for_company(company).where(employee_id: employee_ids).pluck(:employee_id)
      raise Error::PaymentIngestionErrors::ExistingPaymentsError.new(employee_ids_has_payment) if employee_ids_has_payment.present?
    end

    def handle_failed_instances(failed_instances)
      failed_instances.map do |failed_instance|
        {
          employee_id: failed_instance.employee_id,
          errors: failed_instance.errors.full_messages,
        }
      end
    end
end
