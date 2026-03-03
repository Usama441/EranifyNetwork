# EarnyfyNetwork

A Rails application for earning money by completing simple tasks.

## Tech Stack & Background Jobs

- Ruby on Rails 8.0.3
- PostgreSQL
- Redis
- TailwindCSS

## First-Time Setup

```bash
# 1. Clone repository
git clone <repository-url>
cd EarnyfyNetwork

# 2. Install Ruby dependencies
bundle install

# 3. Setup environment variables
cp .env.example .env  # Edit if needed

# 4. Create and migrate database
rails db:create
rails db:migrate
rails db:seed

# 5. Install Python dependencies (for Instagram verification)
pip install -r lib/instagram_ai/requirements.txt --break-system-packages

# 6. Start Redis
redis-server

# 7. Start the application
bin/dev
```

Open `http://localhost:3000` in your browser.

## Background Jobs

```bash
# Start recurring jobs
bin/jobs start --mode=async --recurring-schedule-file=config/recurring.yml

# Manual broadcast jobs
bin/rails runner "BudgetPageBroadcastJob.perform_now(3)"
bin/rails runner "ReportsPageBroadcastJob.perform_now(3)"
bin/rails runner "AudiencePageBroadcastJob.perform_now(3)"
```

## Environment Variables

| Variable | Default |
|----------|---------|
| `DATABASE_USERNAME` | `postgres` |
| `DATABASE_PASSWORD` | (empty) |
| `REDIS_URL` | `redis://localhost:6379/0` |

## Instagram Screenshot Verification

```bash
# Single file
python lib/instagram_ai/insta_ss_verifier.py screenshot.png --debug

# Batch mode
python lib/instagram_ai/insta_ss_verifier.py --batch folder_path --debug
```

## Testing

```bash
# Run tests
rails test

# Run RSpec
bundle exec rspec
```

## License

Proprietary software for EarnyfyNetwork.