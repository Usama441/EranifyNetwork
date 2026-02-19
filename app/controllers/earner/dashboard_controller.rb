class Earner::DashboardController < Earner::BaseController
  def index
    @stats = {
      points: 12_450,
      balance: 1_245,
      tasks_today: 14,
      pending: 3
    }
    @recent_tasks = [
      { id: 1, title: 'Instagram Follow', status: 'Approved', points: 150, date: 'Today, 2:30 PM' },
      { id: 2, title: 'YouTube Subscribe', status: 'Pending', points: 200, date: 'Today, 1:15 PM' },
      { id: 3, title: 'Website Visit', status: 'Approved', points: 50, date: 'Yesterday' }
    ]
    @withdrawal_history = [
      { id: 1, method: 'JazzCash', amount: 2_500, status: 'approved', date: 'Feb 15, 2026', icon: 'jazzcash.png' },
      { id: 2, method: 'Easypaisa', amount: 1_800, status: 'pending', date: 'Feb 18, 2026', icon: 'easypaisa.png' },
      { id: 3, method: 'Bank Transfer', amount: 5_000, status: 'approved', date: 'Feb 10, 2026', icon: 'bank.jpg' }
    ]
    @referral_stats = {
      total: 12,
      active: 8,
      earned: 800
    }
    @recent_referrals = [
      { id: 1, name: 'Ali H.', status: 'active', date: 'Today' },
      { id: 2, name: 'Sara K.', status: 'pending', date: 'Yesterday' },
      { id: 3, name: 'Usman M.', status: 'active', date: '2 days ago' }
    ]
  end
end
