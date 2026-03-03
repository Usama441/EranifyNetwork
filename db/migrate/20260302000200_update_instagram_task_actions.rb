class UpdateInstagramTaskActions < ActiveRecord::Migration[8.0]
  def up
    # Get Instagram platform
    instagram = Platform.find_by(name: 'instagram')
    return unless instagram

    # Deactivate all Instagram actions except 'follow' and 'story_view'
    instagram.task_actions
             .where.not(action: ['follow', 'story_view'])
             .update_all(active: false)
  end

  def down
    # Reactivate all Instagram actions
    instagram = Platform.find_by(name: 'instagram')
    return unless instagram

    instagram.task_actions.update_all(active: true)
  end
end