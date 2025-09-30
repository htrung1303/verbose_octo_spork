# frozen_string_literal: true

class CreatePayments < ActiveRecord::Migration[8.0]
  def change
    create_table :payments do |t|
      t.references :employee, foreign_key: true
      t.references :export_file
      t.date :pay_date, null: false
      t.string :currency, null: false
      t.integer :amount_cents, null: false
      t.integer :status, limit: 2, null: false, default: 0

      t.index [:status, :pay_date]
      t.timestamps
    end
  end
end
