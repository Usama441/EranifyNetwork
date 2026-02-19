class Earner::WalletsController < Earner::BaseController
  def show
    @balance = 1_245
    @pending = 200
    @total_earned = 15_450
    @transactions = [
      { id: 1, type: 'earning', description: 'Instagram Follow Task', amount: 150, date: 'Today, 2:30 PM' },
      { id: 2, type: 'earning', description: 'YouTube Subscribe', amount: 200, date: 'Today, 1:15 PM', status: 'pending' },
      { id: 3, type: 'withdrawal', description: 'Withdrawal to JazzCash', amount: -500, date: 'Yesterday' },
      { id: 4, type: 'earning', description: 'Website Visit', amount: 50, date: 'Yesterday' },
      { id: 5, type: 'referral', description: 'Referral Bonus', amount: 100, date: '2 days ago' }
    ]
  end
end