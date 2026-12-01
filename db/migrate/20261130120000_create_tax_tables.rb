class CreateTaxTables < ActiveRecord::Migration[8.0]
  def change
    create_table :tax_premises do |t|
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

    create_table :simulations do |t|
      t.references :tax_premise, null: false, foreign_key: true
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
    end

    create_table :checklists do |t|
      t.boolean :receita_saude, null: false
      t.boolean :carne_leao, null: false
      t.boolean :income_tax_filed, null: false
      t.boolean :iss_current, null: false
      t.boolean :inss_individual, null: false
      t.timestamps
    end
  end
end
