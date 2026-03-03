class Earner::TasksController < Earner::BaseController
  before_action :set_task, only: [:show, :complete, :submit_instagram_verification]
  before_action :ensure_task_available, only: [:show, :complete, :submit_instagram_verification]

  def index
    @category = params[:category]
    @tasks = load_available_tasks
  end

  def show
    @task_completion = current_user.task_completions.build(task: @task)
  end

  def complete
    completion = @task.complete_by!(current_user, completion_params)
    
    if completion.persisted?
      redirect_to earner_my_tasks_path, notice: "Task submitted successfully! You'll receive #{completion.task.reward_points} points after review."
    else
      redirect_to earner_task_path(@task), alert: 'Unable to complete task. Please try again.'
    end
  end

  # POST /earner/tasks/:id/submit_instagram_verification
  # Submit Instagram follow verification with screenshot
  def submit_instagram_verification
    # Create or get the task completion
    completion = current_user.task_completions.find_or_initialize_by(task: @task)
    
    if completion.persisted? && !completion.pending?
      return redirect_to earner_task_path(@task), alert: 'You have already completed this task.'
    end

    # Validate screenshot is provided
    screenshot = params[:screenshot]
    unless screenshot.present?
      return redirect_to earner_task_path(@task), alert: 'Please upload a screenshot of your follow.'
    end

    # Create the completion if new
    if completion.new_record?
      completion.ip_address = request.remote_ip
      completion.save!
    end

    # Process Instagram verification
    result = Verification::InstagramFollowService.process_verification(
      task_completion: completion,
      screenshot: screenshot
    )

    if result[:success]
      if result[:auto_approved]
        redirect_to earner_my_tasks_path, notice: "Task verified! You've earned #{@task.reward_points} points!"
      else
        redirect_to earner_my_tasks_path, notice: "Verification submitted! Your follow is being verified. You'll receive points after review."
      end
    else
      redirect_to earner_task_path(@task), alert: result[:message] || 'Verification failed. Please try again.'
    end
  rescue StandardError => e
    Rails.logger.error("Instagram verification error: #{e.message}")
    redirect_to earner_task_path(@task), alert: 'Something went wrong. Please try again.'
  end

  private

  def load_available_tasks
    # Get tasks user hasn't completed
    completed_task_ids = current_user.task_completions.pluck(:task_id)
    
    tasks = Task.active.available
                .where.not(id: completed_task_ids)
                .order(created_at: :desc)
    
    # Filter by category if provided
    tasks = tasks.by_type(@category) if @category.present? && @category != 'all'
    
    tasks.map do |task|
      # Auto-generate YouTube thumbnail if cover_image_url is blank
      banner_url = task.cover_image_url.presence || generate_youtube_thumbnail(task)
      
      # Get all task actions from metadata
      task_actions = task.metadata&.dig('task_actions') || [task.metadata&.dig('task_action')].compact
      task_actions = [task.task_type] if task_actions.empty?
      
      {
        id: task.id,
        title: task.title,
        platform: task.platform,
        type: task.task_type,
        actions: task_actions, # Array of all actions
        action: task_actions.first, # Primary action for backward compatibility
        points: task.reward_points,
        total_points: task_actions.sum { |a| task.metadata&.dig('points_per_action', a) || task.reward_points },
        time: task.estimated_time_formatted,
        color: task.platform_color,
        description: task.description,
        proof_required: task.proof_required?,
        banner_url: banner_url
      }
    end
  end

  def generate_youtube_thumbnail(task)
    return nil unless task.platform.to_s.downcase.include?('youtube') && task.url.present?
    
    video_id = PlatformPreviewService.extract_youtube_id(task.url)
    return nil unless video_id
    
    PlatformPreviewService.youtube_thumbnail(video_id)
  end

  def set_task
    @task = Task.find(params[:id])
  end

  def ensure_task_available
    unless @task.can_be_completed_by?(current_user)
      redirect_to earner_tasks_path, alert: 'This task is no longer available for you.'
    end
  end

  def completion_params
    {
      proof_url: params[:proof_url],
      ip_address: request.remote_ip
    }
  end
end
