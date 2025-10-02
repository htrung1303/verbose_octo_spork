# frozen_string_literal: true

class RemovePasswordFromSftpDestinations < ActiveRecord::Migration[8.0]
  def change
    remove_column :sftp_destinations, :password
  end
end
