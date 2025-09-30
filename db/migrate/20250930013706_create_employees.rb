# frozen_string_literal: true

class CreateEmployees < ActiveRecord::Migration[8.0]
  def change
    create_table :employees do |t|
      t.references :company, foreign_key: true
      t.string :name, null: false
      t.string :code, null: false
      t.string :bank_bsb, null: false
      t.string :bank_account, null: false
      t.timestamps
    end
  end
end
