class CreateRateLimitEntries < ActiveRecord::Migration[8.0]
  def change
    create_table :rate_limit_entries, id: false do |t|
      t.string :key, null: false, primary_key: true
      t.integer :count, null: false, default: 0
      t.datetime :expires_at, null: false
    end

    add_index :rate_limit_entries, :expires_at
  end
end
