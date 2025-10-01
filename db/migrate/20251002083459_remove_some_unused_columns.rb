# frozen_string_literal: true

class RemoveSomeUnusedColumns < ActiveRecord::Migration[8.0]
  def change
    remove_column :export_files, :status
    remove_column :export_files, :file_name
    remove_column :export_files, :exported_at
    remove_column :sftp_destinations, :description
  end
end
