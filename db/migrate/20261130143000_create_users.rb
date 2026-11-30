class CreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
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

    add_reference :simulations, :user, foreign_key: true
    add_reference :checklists, :user, foreign_key: true
  end
end
