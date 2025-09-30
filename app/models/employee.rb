# frozen_string_literal: true

class Employee < ApplicationRecord
  belongs_to :company
  has_one :payment, dependent: :destroy

  validates :name, presence: true
  validates :code, presence: true
  validates :bank_bsb, presence: true, format: { with: /\A\d{6}\z/ }
  validates :bank_account, presence: true, format: { with: /\A\d{6}|\d{9}\z/ }
end
