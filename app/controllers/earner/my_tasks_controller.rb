class Earner::MyTasksController < Earner::BaseController
  def index
    @status = params[:status]
    load_tasks
    load_stats
  end

  private

  def load_tasks
    completions = current_user.task_completions.includes(:task).recent
    completions = completions.where(status: @status) if @status.present? && @status != 'all'
    
    @tasks = completions.map do |completion|
      {
        id: completion.id,
        title: completion.task&.title || 'Unknown Task',
        platform: completion.task&.platform,
        type: completion.task&.task_type,
        status: completion.status,
        points: completion.points_awarded || completion.task&.reward_points || 0,
        date: format_date(completion.completed_at),
        completed_at: time_ago(completion.completed_at),
        color: completion.task&.platform_color || '#3b82f6',
        rejection_reason: completion.rejection_reason
      }
    end
  end

  def load_stats
    completions = current_user.task_completions
    
    @stats = {
      total: completions.count,
      pending: completions.pending.count,
      approved: completions.approved.count,
      rejected: completions.rejected.count,
      total_points: completions.approved.sum(:points_awarded),
      pending_points: completions.pending.joins(:task).sum('tasks.reward_points')
    }
  end

  def format_date(date)
    return 'N/A' unless date
    date.today? ? "Today, #{date.strftime('%I:%M %p')}" : date.strftime('%b %d, %Y')
  end

  def time_ago(date)
    return 'N/A' unless date
    ApplicationController.helpers.time_ago_in_words(date) + ' ago'
  end
end
