class CreateSocialAccounts < ActiveRecord::Migration[8.0]
  def change
    create_table :social_accounts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :provider, null: false
      t.string :uid, null: false
      t.string :email
      t.string :name
      t.json :raw_data
      t.timestamps
    end
    
    add_index :social_accounts, [:provider, :uid], unique: true
  end
end