class Advertiser::TasksController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!
  before_action :set_task, only: [:show, :edit, :update, :destroy, :pause, :activate]
  layout 'advertiser_dashboard'

  def index
    @tasks = policy_scope(Task).where(advertiser: current_user)
                                .order(created_at: :desc)
    
    @stats = tasks_stats
    authorize @tasks
  end

  def show
    authorize @task
    @completions = @task.task_completions.includes(:user).order(created_at: :desc).limit(20)
    @stats = {
      total_completions: @task.task_completions.count,
      pending: @task.task_completions.where(status: 'pending').count,
      approved: @task.task_completions.where(status: 'approved').count,
      rejected: @task.task_completions.where(status: 'rejected').count
    }
  end

  def new
    @task = Task.new
    @platforms = Platform.active.order(:name)
    authorize @task
  end

  def create
    @task = Task.new(task_params)
    @task.advertiser = current_user
    @task.status = 'pending'
    authorize @task

    if @task.save
      redirect_to advertiser_task_path(@task), notice: 'Task created successfully!'
    else
      @platforms = Platform.active.order(:name)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @task
    @platforms = Platform.active.order(:name)
  end

  def update
    authorize @task
    if @task.update(task_params)
      redirect_to advertiser_task_path(@task), notice: 'Task updated successfully!'
    else
      @platforms = Platform.active.order(:name)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @task
    @task.destroy
    redirect_to advertiser_tasks_path, notice: 'Task deleted successfully!'
  end

  def pause
    authorize @task
    @task.update!(status: 'paused')
    redirect_to advertiser_task_path(@task), notice: 'Task paused successfully!'
  end

  def activate
    authorize @task
    @task.update!(status: 'active')
    redirect_to advertiser_task_path(@task), notice: 'Task activated successfully!'
  end

  private

  def ensure_advertiser!
    unless current_user.advertiser? || current_user.admin?
      redirect_to root_path, alert: 'Access denied.'
    end
  end

  def set_task
    @task = Task.where(advertiser: current_user).find(params[:id])
  end

  def tasks_stats
    tasks = Task.where(advertiser: current_user)
    {
      total: tasks.count,
      active: tasks.where(status: 'active').count,
      paused: tasks.where(status: 'paused').count,
      completed: tasks.where(status: 'completed').count,
      pending: tasks.where(status: 'pending').count,
      total_completions: TaskCompletion.joins(:task).where(tasks: { advertiser: current_user }).count,
      total_spent: calculate_total_spent
    }
  end

  def calculate_total_spent
    wallet = current_user.wallet
    return 0 unless wallet
    
    wallet.transactions
      .where(transaction_type: 'debit')
      .where('description LIKE ?', '%Campaign%')
      .sum(:amount)
  end

  def task_params
    params.require(:task).permit(
      :title, 
      :description, 
      :instructions,
      :task_type, 
      :platform, 
      :url, 
      :reward_points,
      :status,
      :start_date,
      :end_date,
      :daily_limit,
      :total_budget,
      :max_users,
      :max_completions,
      :manual_approval,
      :proof_required,
      :proof_type,
      :cover_image_url
    )
  end
end