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

ActiveRecord::Schema[8.0].define(version: 2026_12_07_160000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "checklists", id: { type: :string, limit: 36 }, force: :cascade do |t|
    t.boolean "receita_saude", null: false
    t.boolean "carne_leao", null: false
    t.boolean "income_tax_filed", null: false
    t.boolean "iss_current", null: false
    t.boolean "inss_individual", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "user_id", limit: 36
    t.string "place_code"
    t.decimal "amount", precision: 12, scale: 2
    t.integer "quantity", default: 1, null: false
    t.decimal "iss_rate", precision: 8, scale: 6
    t.index ["user_id"], name: "index_checklists_on_user_id"
  end

  create_table "feedbacks", id: { type: :string, limit: 36 }, force: :cascade do |t|
    t.string "user_id", limit: 36, null: false
    t.text "message", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_feedbacks_on_user_id"
  end

  create_table "municipalities", primary_key: "ibge_code", id: :string, force: :cascade do |t|
    t.string "name", null: false
    t.string "state", limit: 2, null: false
    t.string "search_name", null: false
    t.decimal "iss_rate", precision: 8, scale: 6
    t.date "iss_effective_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.virtual "search_vector", type: :tsvector, as: "to_tsvector('simple'::regconfig, (COALESCE(search_name, ''::character varying))::text)", stored: true
    t.index ["search_vector"], name: "index_municipalities_on_search_vector", using: :gin
  end

  create_table "rate_limit_entries", primary_key: "key", id: :string, force: :cascade do |t|
    t.integer "count", default: 0, null: false
    t.datetime "expires_at", null: false
    t.index ["expires_at"], name: "index_rate_limit_entries_on_expires_at"
  end

  create_table "simulations", id: { type: :string, limit: 36 }, force: :cascade do |t|
    t.string "tax_premise_id", limit: 36, null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.integer "quantity", default: 1, null: false
    t.string "period", null: false
    t.boolean "pass_through", default: true, null: false
    t.decimal "monthly_revenue", precision: 12, scale: 2
    t.decimal "base_amount", precision: 12, scale: 2, null: false
    t.decimal "cbs_rate", precision: 10, scale: 6, null: false
    t.decimal "ibs_rate", precision: 10, scale: 6, null: false
    t.decimal "effective_rate", precision: 10, scale: 6, null: false
    t.decimal "cbs_amount", precision: 12, scale: 2, null: false
    t.decimal "ibs_amount", precision: 12, scale: 2, null: false
    t.decimal "tax_total", precision: 12, scale: 2, null: false
    t.decimal "patient_pays", precision: 12, scale: 2, null: false
    t.decimal "psychologist_keeps", precision: 12, scale: 2, null: false
    t.decimal "tax_without_reduction", precision: 12, scale: 2, null: false
    t.decimal "annual_revenue", precision: 12, scale: 2
    t.string "nano_status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "user_id", limit: 36
    t.index ["tax_premise_id"], name: "index_simulations_on_tax_premise_id"
    t.index ["user_id"], name: "index_simulations_on_user_id"
  end

  create_table "tax_premises", id: { type: :string, limit: 36 }, force: :cascade do |t|
    t.integer "year", null: false
    t.string "name", null: false
    t.decimal "cbs_gross", precision: 8, scale: 6, null: false
    t.decimal "ibs_gross", precision: 8, scale: 6, null: false
    t.decimal "reduction_factor", precision: 8, scale: 6, default: "0.4", null: false
    t.boolean "applies_reduction", default: true, null: false
    t.boolean "informative_only", default: false, null: false
    t.decimal "nano_annual_limit", precision: 12, scale: 2, default: "40500.0", null: false
    t.text "summary", null: false
    t.text "legal_basis", null: false
    t.boolean "featured", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["year"], name: "index_tax_premises_on_year", unique: true
  end

  create_table "users", id: { type: :string, limit: 36 }, force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest"
    t.string "provider", default: "password", null: false
    t.string "google_uid"
    t.string "session_token", null: false
    t.datetime "consent_at", null: false
    t.string "consent_version", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "admin", default: false, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true
    t.index ["session_token"], name: "index_users_on_session_token", unique: true
  end

  add_foreign_key "checklists", "users"
  add_foreign_key "feedbacks", "users"
  add_foreign_key "simulations", "tax_premises"
  add_foreign_key "simulations", "users"
end
