# frozen_string_literal: true

class ExportFiles < ActiveRecord::Migration[8.0]
  def change
    create_table :export_files do |t|
      t.references :sftp_destination, foreign_key: true
      t.string :file_name, null: false
      t.string :file_path, null: false
      t.string :file_size, null: false
      t.integer :status, limit: 2, null: false, default: 0
      t.datetime :exported_at
      t.timestamps
    end
  end
end
