class CreateUserRoles < ActiveRecord::Migration[8.1]
  def change
    create_table :user_roles do |t|
      t.references :user, null: false, foreign_key: true
      t.string :role_name
      t.datetime :granted_at

      t.timestamps
    end
  end
end
