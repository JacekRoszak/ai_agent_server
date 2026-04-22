class CreateAttachments < ActiveRecord::Migration[8.1]
  def change
    create_table :attachments do |t|
      t.references :message, null: false, foreign_key: true
      t.string :file_name
      t.string :content_type
      t.integer :file_size
      t.text :extracted_text
      t.string :file_path

      t.timestamps
    end
  end
end
