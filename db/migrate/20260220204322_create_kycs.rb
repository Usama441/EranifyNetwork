class CreateKycs < ActiveRecord::Migration[7.2]
  def change
    create_table :kycs do |t|
      # User Reference (One-to-One)
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      
      # ========== IDENTITY DETAILS ==========
      t.string :full_name, null: false
      t.string :father_name, null: false
      t.string :cnic_number, null: false
      t.date :date_of_birth, null: false
      t.string :mobile_number, null: false
      
      # ========== ADDRESS DETAILS ==========
      t.text :address, null: false
      t.string :city, null: false
      t.string :province, null: false
      t.string :postal_code
      t.string :country, default: 'Pakistan', null: false
      
      # ========== PAYMENT METHOD DETAILS ==========
      t.string :payment_method, null: false
      t.string :account_title, null: false
      t.string :account_number, null: false
      t.string :iban
      
      # ========== STATUS & REVIEW ==========
      t.string :status, default: 'not_submitted', null: false
      t.text :rejection_reason
      t.text :admin_notes
      
      # ========== TIMESTAMPS & REVIEW ==========
      t.datetime :submitted_at
      t.datetime :reviewed_at
      t.datetime :expires_at
      t.references :reviewed_by, foreign_key: { to_table: :users }
      
      t.timestamps
    end
    
    add_index :kycs, :status
    add_index :kycs, :cnic_number, unique: true
  end
end