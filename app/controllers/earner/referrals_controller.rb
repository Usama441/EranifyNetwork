class Earner::ReferralsController < Earner::BaseController
  def index
    @referral_code = 'EAR2024XYZ'
    @referral_link = "https://earnify.com/register?ref=#{@referral_code}"
    @stats = {
      total_referrals: 5,
      active_referrals: 3,
      total_earned: 500,
      pending_bonus: 100
    }
    @referrals = [
      { id: 1, name: 'Ali H.', status: 'active', joined: '2 days ago', earned: 100 },
      { id: 2, name: 'Sara K.', status: 'active', joined: '1 week ago', earned: 100 },
      { id: 3, name: 'Usman M.', status: 'pending', joined: '2 weeks ago', earned: 0 },
      { id: 4, name: 'Fatima A.', status: 'active', joined: '3 weeks ago', earned: 100 },
      { id: 5, name: 'Hassan R.', status: 'inactive', joined: '1 month ago', earned: 100 }
    ]
  end
end