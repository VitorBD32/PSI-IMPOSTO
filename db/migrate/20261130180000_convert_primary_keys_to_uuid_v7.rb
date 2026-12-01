class ConvertPrimaryKeysToUuidV7 < ActiveRecord::Migration[8.0]
  def up
    tax_premises_rows = connection.select_all("SELECT * FROM tax_premises").to_a
    users_rows = connection.select_all("SELECT * FROM users").to_a
    simulations_rows = connection.select_all("SELECT * FROM simulations").to_a
    checklists_rows = connection.select_all("SELECT * FROM checklists").to_a
    feedbacks_rows = connection.select_all("SELECT * FROM feedbacks").to_a

    tax_premise_ids = {}
    tax_premises_rows.each { |row| tax_premise_ids[row["id"]] = SecureRandom.uuid_v7 }

    user_ids = {}
    users_rows.each { |row| user_ids[row["id"]] = SecureRandom.uuid_v7 }

    drop_table :feedbacks
    drop_table :simulations
    drop_table :checklists
    drop_table :users
    drop_table :tax_premises

    create_table :tax_premises, id: { type: :string, limit: 36 } do |t|
      t.integer :year, null: false
      t.string :name, null: false
      t.decimal :cbs_gross, precision: 8, scale: 6, null: false
      t.decimal :ibs_gross, precision: 8, scale: 6, null: false
      t.decimal :reduction_factor, precision: 8, scale: 6, null: false, default: "0.4"
      t.boolean :applies_reduction, null: false, default: true
      t.boolean :informative_only, null: false, default: false
      t.decimal :nano_annual_limit, precision: 12, scale: 2, null: false, default: "40500.00"
      t.text :summary, null: false
      t.text :legal_basis, null: false
      t.boolean :featured, null: false, default: false
      t.timestamps
    end
    add_index :tax_premises, :year, unique: true

    create_table :users, id: { type: :string, limit: 36 } do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.string :password_digest
      t.string :provider, null: false, default: "password"
      t.string :google_uid
      t.string :session_token, null: false
      t.datetime :consent_at, null: false
      t.string :consent_version, null: false
      t.timestamps
    end
    add_index :users, :email, unique: true
    add_index :users, :google_uid, unique: true
    add_index :users, :session_token, unique: true

    create_table :simulations, id: { type: :string, limit: 36 } do |t|
      t.string :tax_premise_id, limit: 36, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.integer :quantity, null: false, default: 1
      t.string :period, null: false
      t.boolean :pass_through, null: false, default: true
      t.decimal :monthly_revenue, precision: 12, scale: 2
      t.decimal :base_amount, precision: 12, scale: 2, null: false
      t.decimal :cbs_rate, precision: 10, scale: 6, null: false
      t.decimal :ibs_rate, precision: 10, scale: 6, null: false
      t.decimal :effective_rate, precision: 10, scale: 6, null: false
      t.decimal :cbs_amount, precision: 12, scale: 2, null: false
      t.decimal :ibs_amount, precision: 12, scale: 2, null: false
      t.decimal :tax_total, precision: 12, scale: 2, null: false
      t.decimal :patient_pays, precision: 12, scale: 2, null: false
      t.decimal :psychologist_keeps, precision: 12, scale: 2, null: false
      t.decimal :tax_without_reduction, precision: 12, scale: 2, null: false
      t.decimal :annual_revenue, precision: 12, scale: 2
      t.string :nano_status, null: false
      t.timestamps
      t.string :user_id, limit: 36
    end
    add_index :simulations, :tax_premise_id
    add_index :simulations, :user_id
    add_foreign_key :simulations, :tax_premises
    add_foreign_key :simulations, :users

    create_table :checklists, id: { type: :string, limit: 36 } do |t|
      t.boolean :receita_saude, null: false
      t.boolean :carne_leao, null: false
      t.boolean :income_tax_filed, null: false
      t.boolean :iss_current, null: false
      t.boolean :inss_individual, null: false
      t.timestamps
      t.string :user_id, limit: 36
    end
    add_index :checklists, :user_id
    add_foreign_key :checklists, :users

    create_table :feedbacks, id: { type: :string, limit: 36 } do |t|
      t.string :user_id, limit: 36, null: false
      t.text :message, null: false
      t.timestamps
    end
    add_index :feedbacks, :user_id
    add_foreign_key :feedbacks, :users

    reinsert_rows(:tax_premises, tax_premises_rows) { |row| row.merge("id" => tax_premise_ids.fetch(row["id"])) }
    reinsert_rows(:users, users_rows) { |row| row.merge("id" => user_ids.fetch(row["id"])) }
    reinsert_rows(:simulations, simulations_rows) do |row|
      row.merge(
        "id" => SecureRandom.uuid_v7,
        "tax_premise_id" => tax_premise_ids.fetch(row["tax_premise_id"]),
        "user_id" => row["user_id"] ? user_ids[row["user_id"]] : nil
      )
    end
    reinsert_rows(:checklists, checklists_rows) do |row|
      row.merge(
        "id" => SecureRandom.uuid_v7,
        "user_id" => row["user_id"] ? user_ids[row["user_id"]] : nil
      )
    end
    reinsert_rows(:feedbacks, feedbacks_rows) do |row|
      row.merge(
        "id" => SecureRandom.uuid_v7,
        "user_id" => user_ids.fetch(row["user_id"])
      )
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private
    def reinsert_rows(table_name, rows)
      return if rows.empty?

      rows.each do |row|
        mapped = yield(row)
        columns = mapped.keys.map { |col| connection.quote_column_name(col) }.join(", ")
        values = mapped.values.map { |val| connection.quote(val) }.join(", ")
        execute "INSERT INTO #{connection.quote_table_name(table_name)} (#{columns}) VALUES (#{values})"
      end
    end
end
