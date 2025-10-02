# frozen_string_literal: true

class Payment < ApplicationRecord
  belongs_to :company
  belongs_to :export_file, optional: true

  enum :status, {
    pending: 0,
    processing: 1,
    exported: 2,
  }

  validates :pay_date, presence: true, comparison: { greater_than_or_equal_to: -> { Date.current } }
  validates :currency, presence: true, inclusion: { in: ["AUD"] }
  validates :employee_id, presence: true
  validates :amount_cents, presence: true, numericality: { greater_than: 0 }
  validates :bank_bsb, presence: true, format: { with: /\A\d{6}\z/, message: "must be exactly 6 digits" }
  validates :bank_account, presence: true, format: { with: /\A\d{6}|\d{9}\z/, message: "must be either 6 or 9 digits" }

  scope :for_company, ->(company) { where(company: company) }
end
