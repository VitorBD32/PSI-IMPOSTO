class AddChargeInputsToChecklists < ActiveRecord::Migration[8.0]
  def change
    add_column :checklists, :place_code, :string
    add_column :checklists, :amount, :decimal, precision: 12, scale: 2
    add_column :checklists, :quantity, :integer, null: false, default: 1
    add_column :checklists, :iss_rate, :decimal, precision: 8, scale: 6
  end
end
