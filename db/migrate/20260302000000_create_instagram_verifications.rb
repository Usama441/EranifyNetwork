class CreateInstagramVerifications < ActiveRecord::Migration[8.0]
  def change
    create_table :instagram_verifications do |t|
      t.references :task_completion, null: false, foreign_key: true, index: false
      t.string :status, default: 'pending' # pending, processing, completed, failed
      
      # Screenshot storage
      t.string :image_filename
      
      # Verification results
      t.boolean :full_screen, default: false
      t.boolean :timestamp_match, default: false
      t.boolean :following_detected, default: false
      t.boolean :username_match, default: false
      t.float :confidence_score, default: 0.0
      t.string :image_hash
      t.string :extracted_username
      t.text :error_message
      t.jsonb :result_data, default: {}
      
      # Review workflow
      t.string :review_status, default: 'pending' # pending, approved, rejected
      t.datetime :reviewed_at
      t.references :reviewer, foreign_key: { to_table: :users }
      t.text :review_notes
      t.datetime :auto_approve_at
      
      t.timestamps
    end
    
    add_index :instagram_verifications, :status
    add_index :instagram_verifications, :image_hash
    add_index :instagram_verifications, :review_status
    add_index :instagram_verifications, :auto_approve_at
    add_index :instagram_verifications, :task_completion_id, unique: true
  end
end