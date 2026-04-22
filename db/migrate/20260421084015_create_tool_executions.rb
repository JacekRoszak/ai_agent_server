class CreateToolExecutions < ActiveRecord::Migration[8.1]
  def change
    create_table :tool_executions do |t|
      t.references :message, null: false, foreign_key: true
      t.string :tool_name
      t.jsonb :input_params
      t.jsonb :output
      t.integer :duration_ms
      t.boolean :success
      t.text :error_message

      t.timestamps
    end
  end
end
