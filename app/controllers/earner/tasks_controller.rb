class Earner::TasksController < Earner::BaseController
  def index
    all_tasks = [
      { id: 1, title: 'Follow Official Page', platform: 'Instagram', type: 'social', points: 150, time: '1 min', color: '#e1306c' },
      { id: 2, title: 'Watch Tutorial Video', platform: 'YouTube', type: 'video', points: 80, time: '3 min', color: '#ff0000' },
      { id: 3, title: 'Install Rewards App', platform: 'Android', type: 'app', points: 500, time: '5 min', color: '#3ddc84' },
      { id: 4, title: 'Visit Store Website', platform: 'Web', type: 'web', points: 50, time: '30 sec', color: '#4285f4' },
      { id: 5, title: 'Like Recent Post', platform: 'TikTok', type: 'social', points: 30, time: '30 sec', color: '#69c9d0' },
      { id: 6, title: 'Share Story', platform: 'Facebook', type: 'social', points: 120, time: '2 min', color: '#1877f2' }
    ]
    
    @category = params[:category]
    
    if @category.present? && @category != 'all'
      @tasks = all_tasks.select { |task| task[:type] == @category }
    else
      @tasks = all_tasks
    end
  end

  def show
    @task = {
      id: params[:id].to_i,
      title: 'Follow Official Page',
      platform: 'Instagram',
      type: 'social',
      points: 150,
      time: '1 min',
      color: '#e1306c',
      instructions: 'Click the link below to visit the Instagram profile. Follow the account and stay following for at least 24 hours.'
    }
  end
end