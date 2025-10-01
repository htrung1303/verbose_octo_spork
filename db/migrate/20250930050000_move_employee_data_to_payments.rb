# frozen_string_literal: true

class MoveEmployeeDataToPayments < ActiveRecord::Migration[8.0]
  def up
    # Remove foreign key constraint and employee reference
    remove_foreign_key :payments, :employees if foreign_key_exists?(:payments, :employees)
    remove_reference :payments, :employee, index: true

    # Add new columns to payments table
    add_column :payments, :employee_id, :string, null: false
    add_column :payments, :bank_bsb, :string, null: false
    add_column :payments, :bank_account, :string, null: false
    add_reference :payments, :company, foreign_key: true, null: false

    # Add indexes for performance
    add_index :payments, :employee_id
    add_index :payments, [:company_id, :employee_id]

    # Drop the employees table
    drop_table :employees
  end

  def down
    # Remove the columns and indexes we added in 'up'
    remove_index :payments, [:company_id, :employee_id] if index_exists?(:payments, [:company_id, :employee_id])
    remove_index :payments, :employee_id if index_exists?(:payments, :employee_id)
    remove_reference :payments, :company, foreign_key: true
    remove_column :payments, :employee_id
    remove_column :payments, :bank_bsb
    remove_column :payments, :bank_account

    # Recreate employees table
    create_table :employees do |t|
      t.references :company, foreign_key: true, null: false
      t.string :name, null: false
      t.string :code, null: false
      t.string :bank_bsb, null: false
      t.string :bank_account, null: false
      t.timestamps
    end

    # Add employee reference back to payments
    add_reference :payments, :employee, foreign_key: true, null: false
  end
end
