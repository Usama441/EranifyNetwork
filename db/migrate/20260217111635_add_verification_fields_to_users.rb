class AddVerificationFieldsToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :first_name, :string
    add_column :users, :last_name, :string
    add_column :users, :phone, :string
    add_column :users, :verification_code, :string
    add_column :users, :code_sent_at, :datetime
    add_column :users, :verified_at, :datetime
  end
end
