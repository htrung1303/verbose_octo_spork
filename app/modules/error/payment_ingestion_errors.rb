# frozen_string_literal: true

module Error::PaymentIngestionErrors
  class BaseError < StandardError
    attr_reader :details

    def initialize(message = nil, details = {})
      super(message)
      @details = details
    end
  end

  class CompanyNotFoundError < BaseError
    def initialize(company_code)
      super("Company not found", { company_code: company_code })
    end
  end

  class DuplicateEmployeeIdError < BaseError
    def initialize(duplicate_id)
      super("Duplicate employee IDs in payload", { duplicate_id: duplicate_id })
    end
  end

  class ExistingPaymentsError < BaseError
    def initialize(existing_employee_ids)
      super("Employees already have payments", { existing_employee_ids: existing_employee_ids })
    end
  end

  class ImportFailedError < BaseError
    def initialize(failed_instances)
      super("Failed to import payments", { failed_instances: failed_instances })
    end
  end
end
