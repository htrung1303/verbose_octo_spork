# frozen_string_literal: true

class SftpDestinations < ActiveRecord::Migration[8.0]
  def change
    create_table :sftp_destinations do |t|
      t.string :name
      t.string :host, null: false
      t.integer :port, default: 22, null: false
      t.string :username, null: false
      t.string :password, null: false
      t.boolean :active, default: true
      t.text :description
      t.timestamps
    end
  end
end
