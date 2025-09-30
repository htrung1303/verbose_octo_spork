# frozen_string_literal: true

class Payment < ApplicationRecord
  belongs_to :employee
  belongs_to :export_file

  enum :status, {
    pending: 0,
    exported: 1,
    failed: 2,
  }

  validates :pay_date, presence: true
  validates :currency, presence: true
  validates :amount_cents, presence: true, numericality: { greater_than: 0 }
end
