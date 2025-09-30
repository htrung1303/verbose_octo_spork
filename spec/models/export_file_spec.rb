# frozen_string_literal: true

require "rails_helper"

RSpec.describe ExportFile, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:sftp_destination) }
    it { is_expected.to have_many(:payments) }
  end
end
