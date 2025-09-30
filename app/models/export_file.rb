# frozen_string_literal: true

class ExportFile < ApplicationRecord
  belongs_to :sftp_destination
  has_many :payments
end
