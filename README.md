# EarnyfyNetwork
                                                                                                              
bin/jobs start --mode=async --recurring-schedule-file=config/recurring.yml
bin/rails runner "BudgetPageBroadcastJob.perform_now(3)"
bin/rails runner "ReportsPageBroadcastJob.perform_now(3)"
bin/rails runner "AudiencePageBroadcastJob.perform_now(3)"


A modern Rails application for earning money by completing simple tasks. This application provides a beautiful landing page with comprehensive functionality for both earners and advertisers.

## Features

- **Beautiful Landing Page**: Modern, responsive design with smooth animations
- **Multiple Task Types**: Social follows, likes, app downloads, website visits, video views, and ad watching
- **Multiple Payment Methods**: JazzCash, Easypaisa, Bank Transfer, and USDT/Crypto
- **Real-time Statistics**: Live counters and platform statistics
- **Interactive Elements**: Tab switching, scroll reveals, and animated counters
- **Mobile Responsive**: Fully responsive design for all devices

## Technology Stack

- **Ruby on Rails 8.0.3**
- **PostgreSQL** for main database (earnyfy_admin_dev)
- **Redis** for caching and session storage
- **TailwindCSS** for styling
- **Import Maps** for JavaScript
- **Turbo Rails** for enhanced user experience

## Database Configuration

The application uses PostgreSQL as the primary database and Redis for caching and sessions.

### Development Database
- **Database**: `earnyfy_admin_dev`
- **Username**: `postgres` (default, configurable via `DATABASE_USERNAME`)
- **Password**: (configurable via `DATABASE_PASSWORD`)

### Redis Configuration
- **URL**: `redis://localhost:6379/0` (default)
- **Pool Size**: 5 connections (configurable via `REDIS_POOL_SIZE`)
- **Caching**: 1 hour expiration with compression
- **Sessions**: 24 hour expiration using cache store

## Installation

### Prerequisites

1. **Ruby 3.0+**
2. **PostgreSQL**
3. **Redis**
4. **Node.js** (for asset compilation)

### Setup Instructions

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd EarnyfyNetwork
   ```

2. **Install Ruby dependencies**
   ```bash
   bundle install
   ```

3. **Install JavaScript dependencies**
   ```bash
   npm install
   ```
   
   **Note**: If you get an npm error about missing package.json, this is expected and normal. Rails 8 uses Import Maps instead of npm for JavaScript dependencies, so you can ignore this error.

4. **Set up environment variables**
   A `.env` file has been created with default configuration. Modify if needed:
   ```bash
   DATABASE_USERNAME=postgres
   DATABASE_PASSWORD=your_password
   REDIS_URL=redis://localhost:6379/0
   ```

5. **Set up the database**
   ```bash
   rails db:create
   rails db:migrate
   ```

6. **Start Redis server**
   ```bash
   redis-server
   ```

7. **Start the development servers**
   ```bash
   # Start both web server and CSS watcher
   bin/dev
   ```
   
   **Alternative**: Start servers separately:
   ```bash
   # Terminal 1: Start web server
   rails server
   
   # Terminal 2: Start CSS watcher
   rails tailwindcss:watch
   ```

8. **Visit the application**
   Open your browser and go to `http://localhost:3000`

## Application Structure

### Landing Page
- **Route**: `/` (root)
- **Controller**: `PagesController#home`
- **View**: `app/views/pages/home.html.erb`

### Key Features

1. **How It Works Section**: Interactive tabs for earners and advertisers
2. **Task Types**: Grid layout showcasing different earning opportunities
3. **Statistics**: Live counters with animation effects
4. **Payment Methods**: Display of supported payment options
5. **Testimonials**: User reviews with star ratings
6. **Call to Action**: Sign-up and advertising buttons

## Asset Pipeline

### CSS
- Main application styles: `app/assets/stylesheets/application.css`
- Landing page styles: `app/assets/stylesheets/landing_page.css`

### JavaScript
- Main application scripts: `app/javascript/application.js`
- Landing page scripts: `app/javascript/landing_page.js`

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `DATABASE_USERNAME` | PostgreSQL username | `postgres` |
| `DATABASE_PASSWORD` | PostgreSQL password | (empty) |
| `DATABASE_HOST` | PostgreSQL host | `localhost` |
| `REDIS_URL` | Redis connection URL | `redis://localhost:6379/0` |
| `REDIS_POOL_SIZE` | Redis connection pool size | `5` |

## Development

### Running Tests
```bash
rails test
```

### Code Quality
```bash
# Run RuboCop for code style
bundle exec rubocop

# Run Brakeman for security analysis
bundle exec brakeman
```

### Database Management
```bash
# Create database
rails db:create

# Run migrations
rails db:migrate

# Seed database (if seeds are available)
rails db:seed
```

## Production Deployment

This application is configured for deployment with Kamal. See `config/deploy.yml` for deployment configuration.

### Production Requirements
- PostgreSQL database
- Redis server
- SSL certificate for HTTPS
- Environment variables configured

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for your changes
5. Run the test suite
6. Submit a pull request

## License

This application is proprietary software for EarnyfyNetwork.

## Support

For support and questions, please contact the development team.