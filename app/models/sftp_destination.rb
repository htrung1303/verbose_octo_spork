# frozen_string_literal: true

class SftpDestination < ApplicationRecord
  has_many :export_files
end
