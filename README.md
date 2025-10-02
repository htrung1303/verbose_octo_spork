# Payroll Export System

A Rails 8 API application for automated payroll file generation and SFTP export with robust error handling and background job processing.

## 🚀 Features

### Core Functionality
- **Automated Payroll Export**: Daily scheduled export of payment data to TXT format
- **SFTP Integration**: Secure file transfer to remote servers with SSH key authentication
- **Duplicate Prevention**: Atomic processing to prevent concurrent export conflicts
- **Error Handling**: Retry logic for transient errors, permanent error detection

### Technical Stack
- **Rails 8 API**: Modern Ruby on Rails API-only application
- **PostgreSQL**: Primary database with advanced querying capabilities
- **Redis**: Caching and background job queue backend
- **Sidekiq**: Background job processing with cron scheduling
- **Docker**: Containerized development and deployment
- **RSpec**: Comprehensive test suite with factories

## 📋 Prerequisites

### For Docker Development (Recommended)
- Docker 20.10+
- Docker Compose 2.0+

### For Local Development
- Ruby 3.4.2
- PostgreSQL 12+
- Redis 6+

## 🛠️ Quick Start

### Option 1: Docker Setup (Recommended)

1. **Clone and Setup**
   ```bash
   git clone <repository-url>
   cd verbose_octo_spork
   
   # Create environment file from example
   cp .env.example .env
   # Edit .env with your specific configuration
   ```

2. **Start All Services**
   ```bash
   # Build and start all containers
   docker-compose up --build
   
   # In another terminal, setup database
   docker-compose exec api bin/rails db:create db:migrate db:seed
   ```

3. **Access the Application**
  # Docker
   - API: http://localhost:3001
   - Sidekiq Dashboard: http://localhost:3001/sidekiq
  # Local
   - API: http://localhost:3000
   - Sidekiq Dashboard: http://localhost:3000/sidekiq

### Option 2: Local Development

1. **Install Dependencies**
   ```bash
   bundle install
   ```

2. **Setup Database**
   ```bash
   # Configure database connection in config/database.yml
   rails db:create db:migrate db:seed
   ```

3. **Start Services**
   ```bash
   # Terminal 1: Redis
   redis-server
   
   # Terminal 2: Sidekiq
   bundle exec sidekiq -C config/sidekiq.yml
   
   # Terminal 3: Rails server
   rails server
   ```

## 🏗️ Architecture

### Data Models
- **Company**: Organizations with payroll processing
- **Payment**: Individual payment records with employee details
- **SftpDestination**: SFTP server configurations
- **ExportFile**: Export history and file metadata

### Services
- **ExportPayrollFileService**: Core payroll export logic
- **SftpExportService**: SFTP file transfer with error handling
- **PaymentsIngestionForm**: Bulk payment data processing

### Background Jobs
- **ExportPayrollJob**: Scheduled daily payroll export (5:00 PM)
- Automatic retry logic for transient failures
- Exponential backoff strategy (5 attempts)

## 📊 API Endpoints

### Monitoring
- `GET /sidekiq` - Background job monitoring dashboard

### Payment Processing
- `POST /api/v1/payments` - Bulk payment ingestion

## 🔧 Configuration

### Environment Variables

Copy `.env.example` to `.env` and configure the following variables:

```bash
# Rails Configuration
RAILS_ENV=development
RAILS_MAX_THREADS=5
RAILS_LOG_LEVEL=info
API_HOST=localhost:3000
PORT=3000

# Database Configuration
DB_HOST=localhost          # Use 'db' for Docker, 'localhost' for local development
DB_PORT=5432
DB_USERNAME=postgres
DB_PASSWORD=password

# Redis Configuration
REDIS_URL=redis://localhost:6379    # Use 'redis://redis:6379' for Docker

# SFTP Configuration
SFTP_PUBLIC_KEY_PATH=tmp/sftp_key.pem    # Path to your SSH public key for SFTP
```

Please note that, if you are running the application in Docker, DB_HOST should be set to 'db' with DB_PORT is 5433 and REDIS_URL should be set to 'redis://redis:6379' respectively, according to the docker-compose.yml file.
Otherwise, you should set DB_HOST to 'localhost' with DB_PORT is 5432 and REDIS_URL to 'redis://localhost:6379' respectively. You can find the below values for reference.


#### Docker vs Local Development

**For Docker development**, update these values in your `.env`:
```bash
DB_HOST=db
DB_PORT=5433
REDIS_URL=redis://redis:6379
```

**For local development**, use the default values:
```bash
DB_HOST=localhost
DB_PORT=5432
REDIS_URL=redis://localhost:6379
```

### SFTP Setup

1. **Generate SSH Key Pair**
   ```bash
   ssh-keygen -t rsa -b 4096 -f ~/.ssh/payroll_export_key
   ```

2. **Configure SFTP Destination**
   1. I have already setup a SFTP server on AWS EC2. So please run the database seed to create the SFTP destination.
   2. The SSH public key will be provided via email. Please update the SFTP_PUBLIC_KEY_PATH in your .env file to the path of the SSH public key.
   3. Feel free to do any test with the SFTP server.

3. **Update Environment Variable**
   ```bash
   # In your .env file
   SFTP_PUBLIC_KEY_PATH=/path/to/payroll_export_sftp_public_key
   ```

## 🔄 Usage

### Automated Daily Export

The system automatically exports payroll files daily at 5:00 PM via Sidekiq cron:

```yaml
# config/schedule.yml
export_payroll:
  class: ExportPayrollJob
  cron: "00 17 * * *"
```

### Manual Export

#### Via Rake Task (Interactive)
Rake task is recommended for manual export with the arguments as follows:
- path: The path to the directory where the payroll file will be exported
- time: The date of the payroll file
- sftp_export: Whether to export to SFTP (true/false). If set to false, the file will be exported to a local directory which is defined in the path argument.

```bash
# Docker
docker-compose exec api bundle exec rake "payroll_file:export[uploads/payroll,2024-01-15,true]"

# Local
bundle exec rake "payroll_file:export[uploads/payroll,2024-01-15,true]"
```

#### Via Rails Console
```ruby
# Export to SFTP
ExportPayrollFileService.new("uploads/payroll", Date.current, sftp_export: true).perform

# Export locally only
ExportPayrollFileService.new("uploads/payroll", Date.current, sftp_export: false).perform
```

#### Via Background Job
```ruby
# Schedule immediate export
ExportPayrollJob.perform_later

# Schedule for specific time
ExportPayrollJob.set(wait: 1.hour).perform_later
```

### Payment Data Ingestion

```bash
# Bulk import payments via API
curl -X POST http://localhost:3001/api/v1/payments \
  -H "Content-Type: application/json" \
  -d '{
    "payments": [
      {
        "company_code": "COMP001",
        "employee_id": "EMP001",
        "bank_bsb": "123456",
        "bank_account": "987654321",
        "amount_cents": 100000,
        "currency": "AUD",
        "pay_date": "2024-01-15"
      }
    ]
  }'
```

## 🧪 Testing

### RSpec Test Suite

The application includes comprehensive RSpec tests covering all components:

```bash
# Run all tests
docker-compose exec api bundle exec rspec

# Run specific test suites
docker-compose exec api bundle exec rspec spec/services/
docker-compose exec api bundle exec rspec spec/models/
docker-compose exec api bundle exec rspec spec/requests/
docker-compose exec api bundle exec rspec spec/forms/

# With detailed output
docker-compose exec api bundle exec rspec --format documentation
```

**Test Coverage:**
- ✅ **Models**: Payment, Company, SftpDestination, ExportFile
  - Validations (BSB format, currency, amounts)
  - Associations and relationships
  - Status enums and transitions
  
- ✅ **Services**: ExportPayrollFileService, SftpExportService
  - File generation logic
  - SFTP upload operations
  - Error handling and rollback

  
- ✅ **Forms**: PaymentsIngestionForm
  - Bulk payment validation
  - Duplicate employee ID detection
  - Import error handling
  
- ✅ **API**: Payments endpoint
  - Successful payment creation
  - Validation error responses
  - Bulk import functionality

### End-to-End Test Results

**Complete test documentation with actual results**: [E2E_TEST.md](E2E_TEST.md)

The E2E test demonstrates the complete workflow:
1. ✅ Payment ingestion via REST API
2. ✅ Database storage with `pending` status  
3. ✅ Payroll export processing
4. ✅ Status update to `exported`
5. ✅ TXT file generation (comma-separated format)
6. ✅ Export file record creation


**Run the E2E test suite:**
```bash
# Automated test script with 4 test scenarios
./run_e2e_test.sh
```

**Or test manually:**
```bash
# 1. Create payments via API
curl -X POST http://localhost:3001/api/v1/payments \
  -H "Content-Type: application/json" \
  -d '{
    "company_id": "comp001",
    "payments": [{
      "employee_id": "TEST001",
      "bank_bsb": "123456",
      "bank_account": "987654321",
      "amount_cents": 150000,
      "currency": "AUD",
      "pay_date": "'$(date +%Y-%m-%d)'"
    }]
  }'

# 2. Run export
docker-compose exec api bin/rails runner "
  ExportPayrollFileService.new('tmp/demo', Date.current, sftp_export: false).perform
"

# 3. View results
docker-compose exec api cat tmp/demo/Payroll_$(date +%Y%m%d).txt
```

**Expected Output:**
```
comp001,TEST001,123456,987654321,150000,AUD,2025-10-03
```

### Code Quality

```bash
# Ruby linting
bundle exec rubocop

# Security analysis
bundle exec brakeman
```

## 🚨 Error Handling

The system implements intelligent error categorization:

### Retryable Errors (Auto-retry up to 5 times)
- Network connection issues
- Temporary server failures
- Temporary file system problems
- Unknown errors (treated as retryable)

### Permanent Errors (No retry, requires manual intervention)
- Authentication failures
- Configuration errors (missing SFTP destination)
- Data validation errors
- Permission denied errors

### Monitoring Failed Jobs
1. Visit Sidekiq dashboard: http://localhost:3001/sidekiq
2. Check "Failed" tab for permanent failures
3. Review logs for error details
4. Fix underlying issues and retry manually

## 🔍 Troubleshooting

### Logs
```bash
# Application logs
docker-compose logs -f api

# Sidekiq logs
docker-compose logs -f sidekiq

# Database logs
docker-compose logs -f db
```
