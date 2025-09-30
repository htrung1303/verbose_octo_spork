# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_09_30_043541) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "companies", force: :cascade do |t|
    t.string "name"
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "employees", force: :cascade do |t|
    t.bigint "company_id"
    t.string "name", null: false
    t.string "code", null: false
    t.string "bank_bsb", null: false
    t.string "bank_account", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_employees_on_company_id"
  end

  create_table "export_files", force: :cascade do |t|
    t.bigint "sftp_destination_id"
    t.string "file_name", null: false
    t.string "file_path", null: false
    t.string "file_size", null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.datetime "exported_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["sftp_destination_id"], name: "index_export_files_on_sftp_destination_id"
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "employee_id"
    t.bigint "export_file_id"
    t.date "pay_date", null: false
    t.string "currency", null: false
    t.integer "amount_cents", null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_payments_on_employee_id"
    t.index ["export_file_id"], name: "index_payments_on_export_file_id"
    t.index ["status", "pay_date"], name: "index_payments_on_status_and_pay_date"
  end

  create_table "sftp_destinations", force: :cascade do |t|
    t.string "name"
    t.string "host", null: false
    t.integer "port", default: 22, null: false
    t.string "username", null: false
    t.string "password", null: false
    t.boolean "active", default: true
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  add_foreign_key "employees", "companies"
  add_foreign_key "export_files", "sftp_destinations"
  add_foreign_key "payments", "employees"
end
