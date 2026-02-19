# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

# Seed Users
puts "Seeding users..."

# Earner User
earner = User.find_or_create_by!(email: 'earner@example.com') do |user|
  user.first_name = 'John'
  user.last_name = 'Doe'
  user.phone = '+1234567890'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.role = :earner
  user.verified_at = Time.current
end
puts "Created earner user: #{earner.email} (Role: #{earner.role})"

# Advertiser User
advertiser = User.find_or_create_by!(email: 'advertiser@example.com') do |user|
  user.first_name = 'Jane'
  user.last_name = 'Smith'
  user.phone = '+0987654321'
  user.password = 'password123'
  user.password_confirmation = 'password123'
  user.role = :advertiser
  user.verified_at = Time.current
end
puts "Created advertiser user: #{advertiser.email} (Role: #{advertiser.role})"

puts "\n=== Seed Complete ==="
puts "Earner Login:    email: earner@example.com, password: password123"
puts "Advertiser Login: email: advertiser@example.com, password: password123"