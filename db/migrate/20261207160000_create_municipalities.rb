class CreateMunicipalities < ActiveRecord::Migration[8.0]
  def up
    create_table :municipalities, id: false do |t|
      t.string :ibge_code, primary_key: true
      t.string :name, null: false
      t.string :state, limit: 2, null: false
      t.string :search_name, null: false
      t.decimal :iss_rate, precision: 8, scale: 6
      t.date :iss_effective_on
      t.timestamps
    end

    execute <<~SQL
      ALTER TABLE municipalities
      ADD COLUMN search_vector tsvector
      GENERATED ALWAYS AS (to_tsvector('simple', coalesce(search_name, ''))) STORED
    SQL

    add_index :municipalities, :search_vector, using: :gin, name: "index_municipalities_on_search_vector"
  end

  def down
    drop_table :municipalities
  end
end
