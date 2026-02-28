# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "=== Seeding Database ==="

# ============================================
# System Settings
# ============================================
puts "\nSeeding System Settings..."

system_settings = {
  'minimum_withdrawal_amount' => { value: '500', data_type: 'integer', description: 'Minimum withdrawal amount in Rupees' },
  'points_to_rupee_rate' => { value: '10', data_type: 'integer', description: 'Points per Rupee conversion rate' },
  'referral_first_bonus' => { value: '20', data_type: 'integer', description: 'First referral bonus in points' },
  'referral_subsequent_bonus' => { value: '40', data_type: 'integer', description: 'Subsequent referral bonus in points' },
  'referral_max_count' => { value: '10', data_type: 'integer', description: 'Maximum referrals for bonus' },
  'referral_max_bonus' => { value: '1000', data_type: 'integer', description: 'Maximum total referral bonus in points' },
  'referral_percentage' => { value: '1.2', data_type: 'float', description: 'Percentage of referee earnings given to referrer' },
  'task_approval_mode' => { value: 'manual', data_type: 'string', description: 'Task approval mode: manual or auto' },
  'streak_bonus_thresholds' => { value: '{"7": 50, "14": 100, "30": 500}', data_type: 'json', description: 'Streak bonus thresholds' }
}

system_settings.each do |key, config|
  SystemSetting.find_or_create_by!(key: key) do |setting|
    setting.value = config[:value]
    setting.data_type = config[:data_type]
    setting.description = config[:description]
  end
  puts "  - #{key}: #{config[:value]}"
end

# ============================================
# Admin User
# ============================================
puts "\nSeeding Users..."

admin = User.find_or_create_by!(email: 'admin@earnyfy.com') do |user|
  user.first_name = 'Admin'
  user.last_name = 'User'
  user.phone = '+923001234567'
  user.password = 'Admin@123'
  user.password_confirmation = 'Admin@123'
  user.role = :admin
  user.verified_at = Time.current
end
puts "  - Admin: #{admin.email}"

# Earner User
earner = User.find_or_create_by!(email: 'earner@example.com') do |user|
  user.first_name = 'John'
  user.last_name = 'Doe'
  user.phone = '+923009876543'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.role = :earner
  user.verified_at = Time.current
 
end
puts "  - Earner: #{earner.email}"

# Advertiser User
advertiser = User.find_or_create_by!(email: 'advertiser@example.com') do |user|
  user.first_name = 'Jane'
  user.last_name = 'Smith'
  user.phone = '+923005551234'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.role = :advertiser
  user.verified_at = Time.current
end
puts "  - Advertiser: #{advertiser.email}"

# Additional earners for testing
first_names = ['Ahmed', 'Sara', 'Ali', 'Fatima', 'Hassan']
last_names = ['Khan', 'Ahmed', 'Malik', 'Hussain', 'Raza']
5.times do |i|
  User.find_or_create_by!(email: "earner#{i + 2}@example.com") do |user|
    user.first_name = first_names[i]
    user.last_name = last_names[i]
    user.phone = "+92300#{rand(1000000..9999999)}"
    user.password = 'password123'
    user.password_confirmation = 'password123'
    user.role = :earner
    user.verified_at = Time.current
  end
end
puts "  - Created 5 additional earner users"

# ============================================
# Sample Tasks
# ============================================
puts "\nSeeding Tasks..."

tasks_data = [
  { title: 'Follow Instagram Account', task_type: 'social', platform: 'instagram', reward_points: 15, estimated_time: 60, color: '#e1306c' },
  { title: 'Watch YouTube Video', task_type: 'video', platform: 'youtube', reward_points: 20, estimated_time: 180, color: '#ff0000' },
  { title: 'Download & Install App', task_type: 'app', platform: 'android', reward_points: 50, estimated_time: 300, color: '#3ddc84' },
  { title: 'Visit Website', task_type: 'website', platform: 'web', reward_points: 10, estimated_time: 120, color: '#3b82f6' },
  { title: 'Complete Survey', task_type: 'survey', platform: 'web', reward_points: 30, estimated_time: 240, color: '#8b5cf6' },
  { title: 'Like TikTok Video', task_type: 'social', platform: 'tiktok', reward_points: 12, estimated_time: 45, color: '#69c9d0' },
  { title: 'Follow Twitter Account', task_type: 'social', platform: 'twitter', reward_points: 15, estimated_time: 60, color: '#1da1f2' },
  { title: 'Facebook Page Like', task_type: 'social', platform: 'facebook', reward_points: 18, estimated_time: 90, color: '#1877f2' },
  { title: 'iOS App Download', task_type: 'app', platform: 'ios', reward_points: 55, estimated_time: 300, color: '#147efb' },
  { title: 'Sign Up for Newsletter', task_type: 'website', platform: 'web', reward_points: 25, estimated_time: 120, color: '#10b981' }
]

tasks_data.each do |task_data|
  Task.find_or_create_by!(title: task_data[:title]) do |task|
    task.description = "Complete this task to earn #{task_data[:reward_points]} points"
    task.instructions = "Follow the instructions carefully to complete this #{task_data[:task_type]} task."
    task.task_type = task_data[:task_type]
    task.platform = task_data[:platform]
    task.reward_points = task_data[:reward_points]
    task.estimated_time = task_data[:estimated_time]
    task.color = task_data[:color]
    task.status = 'active'
    task.advertiser_id = advertiser.id
    task.max_users = 100
  end
  puts "  - #{task_data[:title]} (#{task_data[:reward_points]} pts)"
end

# ============================================
# Credit wallets for testing
# ============================================
puts "\nCrediting test wallets..."

# Credit earner wallet with Rs. 100 (1000 points)
if earner.wallet&.balance.to_i == 0
  earner.wallet&.credit!(
    100.00,
    transaction_type: 'bonus',
    description: 'Welcome bonus for testing'
  )
  puts "  - Credited Rs. 100 (1000 points) to #{earner.email}"
end

# Credit advertiser wallet with Rs. 1000 (10000 points)
if advertiser.wallet&.balance.to_i == 0
  advertiser.wallet&.credit!(
    10000.00,
    transaction_type: 'bonus',
    description: 'Initial deposit for testing - 10000 points'
  )
  puts "  - Credited Rs. 1000 (10000 points) to #{advertiser.email}"
else
  # Update existing wallet to have 10000 points
  advertiser.wallet&.update!(
    balance: 1000.00,
    total_points: 10000
  )
  puts "  - Updated #{advertiser.email} wallet to Rs. 1000 (10000 points)"
end

puts "\n=== Seed Complete ==="
puts "\nLogin Credentials:"
puts "  Admin:      admin@earnyfy.com / Admin@123"
puts "  Earner:     earner@example.com / password123"
puts "  Advertiser: advertiser@example.com / password123"
puts "\nWallet Balances:"
puts "  Earner:     Rs. 100 (1000 points)"
puts "  Advertiser: Rs. 1000 (10000 points)"
