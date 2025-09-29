# Verbose Octo Spork - Rails API

A Rails 8 API application with PostgreSQL, Redis, and Sidekiq configured for Docker development.

## Quick Start with Docker

The fastest way to get started is using Docker Compose:

```bash
# Clone the repository
git clone <repository-url>
cd verbose_octo_spork

# Start all services (Rails, PostgreSQL, Redis, Sidekiq)
docker-compose up --build

# Access the application
# API: http://localhost:3000
# Health check: http://localhost:3000/up
# Sidekiq dashboard: http://localhost:3000/sidekiq
```

## Architecture

This application includes:
- **Rails 8 API**: Main web application
- **PostgreSQL**: Primary database
- **Redis**: Caching and job queue backend
- **Sidekiq**: Background job processing

## Development Setup

### Option 1: Docker (Recommended)

See [DOCKER_SETUP.md](DOCKER_SETUP.md) for comprehensive Docker setup instructions.

### Option 2: Local Development

#### Prerequisites
- Ruby 3.4.2
- PostgreSQL 12+
- Redis 6+

#### Setup
```bash
# Install dependencies
bundle install

# Setup database
rails db:setup

# Start services
redis-server
bundle exec sidekiq -C config/sidekiq.yml

# Start Rails server
rails server
```

## Configuration

### Environment Variables
- `DATABASE_URL`: PostgreSQL connection string
- `REDIS_URL`: Redis connection string  

### Database Configuration
The application uses PostgreSQL in all environments. Configure via environment variables:
- `DB_HOST`: Database host (default: localhost)
- `DB_PORT`: Database port (default: 5432)

## Background Jobs

Background jobs are processed using Sidekiq with Redis as the backend.

### Testing Jobs
```bash
# In Rails console
SampleJob.perform_later("Hello World!")

# Monitor jobs at http://localhost:3000/sidekiq
```

## API Endpoints

- `GET /up` - Health check endpoint
- `GET /sidekiq` - Sidekiq web interface

## Testing

```bash
# Run test suite
docker-compose exec web rails test

# Or locally
rails test
```

## Deployment

The application is containerized and ready for deployment with:
- Docker
- Kubernetes
- Heroku
- Any container orchestration platform

See [DOCKER_SETUP.md](DOCKER_SETUP.md) for production considerations.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## License

This project is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
