class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email
      t.string :full_name
      t.integer :helpdesk_user_id
      t.datetime :last_login_at
      t.boolean :active, default: true, null: false

      t.timestamps
    end
    add_index :users, :email, unique: true
  end
end
