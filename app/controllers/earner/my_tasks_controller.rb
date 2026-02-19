class Earner::MyTasksController < Earner::BaseController
  def index
    @tasks = [
      { id: 1, title: 'Instagram Follow', status: 'approved', points: 150, date: 'Today, 2:30 PM' },
      { id: 2, title: 'YouTube Subscribe', status: 'pending', points: 200, date: 'Today, 1:15 PM' },
      { id: 3, title: 'Website Visit', status: 'approved', points: 50, date: 'Yesterday' },
      { id: 4, title: 'TikTok Like', status: 'rejected', points: 30, date: 'Yesterday' }
    ]
  end
end