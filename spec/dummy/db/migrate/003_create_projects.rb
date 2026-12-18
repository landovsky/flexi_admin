# frozen_string_literal: true

# Demo resource for double-click to edit: one column per field type the gem renders.
class CreateProjects < ActiveRecord::Migration[7.1]
  def change
    create_table :projects do |t|
      t.string :name, null: false
      t.string :code
      t.string :website
      t.decimal :budget, precision: 12, scale: 2
      t.integer :team_size
      t.date :starts_on
      t.datetime :deadline_at
      t.text :summary
      t.text :description
      t.boolean :active, default: true, null: false
      t.boolean :archived, default: false, null: false
      t.string :priority, default: 'normal'
      t.string :status, default: 'planned'
      t.references :owner, foreign_key: { to_table: :users }

      t.timestamps
    end
  end
end
