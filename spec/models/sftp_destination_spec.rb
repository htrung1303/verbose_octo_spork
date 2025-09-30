# frozen_string_literal: true

require "rails_helper"

RSpec.describe SftpDestination, type: :model do
  describe "associations" do
    it { is_expected.to have_many(:export_files) }
  end
end
