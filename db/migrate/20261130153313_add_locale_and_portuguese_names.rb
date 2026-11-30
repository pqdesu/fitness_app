# The language each user reads the app in, and a Portuguese name for what the users keep in
# shared lists (catalogue exercises, equipment, set tags). Empty means the name shows as typed.
class AddLocaleAndPortugueseNames < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :locale, :string, default: "en", null: false
    add_column :exercises, :name_pt, :string
    add_column :equipment_items, :name_pt, :string
    add_column :set_tags, :name_pt, :string
  end
end
