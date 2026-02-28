class CreateCampaignDrafts < ActiveRecord::Migration[8.0]
  def change
    create_table :campaign_drafts do |t|
      t.references :user, null: false, foreign_key: true
      t.jsonb :draft_data, null: false, default: {}
      t.string :current_step
      t.string :platform
      t.string :title
      t.datetime :expires_at
      t.timestamps
    end
    
    add_index :campaign_drafts, :expires_at
    add_index :campaign_drafts, [:user_id, :updated_at]
  end
end