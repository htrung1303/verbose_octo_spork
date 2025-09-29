# Docker Setup for Rails API with PostgreSQL, Redis, and Sidekiq

This document explains how to set up and run the Rails API application using Docker with PostgreSQL, Redis, and Sidekiq services.

## Architecture Overview

The Docker setup includes:
- **Rails API**: Main web application running on port 3000
- **PostgreSQL**: Database server running on port 5432
- **Redis**: In-memory data store for caching and job queues on port 6379
- **Sidekiq**: Background job processor

## Prerequisites

- Docker Engine 20.10+
- Docker Compose 2.0+
- Git

## Quick Start

1. **Clone and navigate to the repository**:
   ```bash
   cd /path/to/verbose_octo_spork
   ```

2. **Create environment file** (optional):
   ```bash
   cp docker.env.example .env
   # Edit .env with your preferred settings
   ```

3. **Build and start all services**:
   ```bash
   docker-compose up --build
   ```

4. **Access the application**:
   - Rails API: http://localhost:3000
   - Health check: http://localhost:3000/up
   - Sidekiq dashboard: http://localhost:3000/sidekiq

## Detailed Setup

### Environment Configuration

Copy the example environment file and customize as needed:

```bash
cp docker.env.example .env
```

Key environment variables:
- `DB_PASSWORD`: PostgreSQL password (default: password)
- `REDIS_URL`: Redis connection URL

### Building the Application

Build the Docker images:
```bash
docker-compose build
```

### Starting Services

Start all services in detached mode:
```bash
docker-compose up -d
```

Start with logs visible:
```bash
docker-compose up
```

### Database Setup

The database will be automatically created and migrated when the web service starts. If you need to run migrations manually:

```bash
docker-compose exec web rails db:create
docker-compose exec web rails db:migrate
docker-compose exec web rails db:seed
```

## Service Details

### Web Service (Rails API)
- **Port**: 3000
- **Health Check**: `/up` endpoint
- **Dependencies**: PostgreSQL, Redis
- **Command**: Rails server

### Database Service (PostgreSQL)
- **Image**: postgres:16
- **Port**: 5432
- **Database**: `verbose_octo_spork_development`
- **Username**: postgres
- **Password**: password (configurable)

### Cache Service (Redis)
- **Image**: redis:7-alpine
- **Port**: 6379
- **Persistence**: Data volume mounted

### Background Jobs (Sidekiq)
- **Queue Adapter**: Sidekiq
- **Redis Backend**: Shared with cache service
- **Web Interface**: `/sidekiq` route

## Common Commands

### Development

```bash
# Start all services
docker-compose up

# Start in background
docker-compose up -d

# View logs
docker-compose logs -f

# Stop all services
docker-compose down

# Restart a specific service
docker-compose restart web
```

### Database Operations

```bash
# Access PostgreSQL console
docker-compose exec db psql -U postgres -d verbose_octo_spork_development

# Run Rails console
docker-compose exec web rails console

# Run database migrations
docker-compose exec web rails db:migrate

# Reset database
docker-compose exec web rails db:drop db:create db:migrate db:seed
```

### Background Jobs

```bash
# Test a background job
docker-compose exec web rails console
> SampleJob.perform_later("Hello from Sidekiq!")

# View Sidekiq dashboard
# Visit http://localhost:3000/sidekiq
```

### Debugging

```bash
# Enter container shell
docker-compose exec web bash

# View service logs
docker-compose logs web
docker-compose logs sidekiq
docker-compose logs db
docker-compose logs redis

# Check service status
docker-compose ps
```

## Data Persistence

The setup includes persistent volumes for:
- **PostgreSQL data**: `postgres_data` volume
- **Redis data**: `redis_data` volume  
- **Bundle cache**: `bundle_cache` volume (for faster rebuilds)

## Production Considerations

For production deployment:

1. **Security**:
   - Change default passwords
   - Use Docker secrets for sensitive data
   - Enable SSL/TLS

2. **Performance**:
   - Increase Sidekiq concurrency
   - Configure connection pooling
   - Set appropriate resource limits

3. **Monitoring**:
   - Add health checks
   - Set up logging aggregation
   - Monitor resource usage

## Troubleshooting

### Common Issues

1. **Port conflicts**: Ensure ports 3000, 5432, and 6379 are available
2. **Permission issues**: Check Docker daemon permissions
3. **Memory issues**: Increase Docker memory allocation if needed

### Clean Reset

To completely reset the environment:

```bash
docker-compose down -v
docker-compose build --no-cache
docker-compose up
```

## File Structure

```
.
├── docker-compose.yml          # Multi-service configuration
├── Dockerfile                  # Rails application image
├── docker.env.example         # Environment variables template
├── config/
│   ├── database.yml           # PostgreSQL configuration
│   ├── initializers/
│   │   ├── redis.rb           # Redis setup
│   │   └── sidekiq.rb         # Sidekiq configuration
│   ├── sidekiq.yml            # Sidekiq queue configuration
│   └── routes.rb              # Sidekiq web interface route
└── app/
    └── jobs/
        └── sample_job.rb      # Example background job
```

## Testing Background Jobs

To test the Sidekiq setup:

1. Start the services: `docker-compose up`
2. Open Rails console: `docker-compose exec web rails console`
3. Queue a job: `SampleJob.perform_later("test message")`
4. Check Sidekiq dashboard: http://localhost:3000/sidekiq
5. View logs: `docker-compose logs sidekiq`

## Support

For issues related to:
- **Rails**: Check application logs in `docker-compose logs web`
- **Database**: Verify PostgreSQL connection in `docker-compose logs db`
- **Background jobs**: Monitor Sidekiq dashboard and logs
- **Redis**: Check connectivity with `docker-compose exec redis redis-cli ping`
