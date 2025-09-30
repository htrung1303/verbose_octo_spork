# frozen_string_literal: true

require "sidekiq"

# Sidekiq configuration
redis_url = URI.join(ENV.fetch("REDIS_URL"), Settings.redis.sidekiq_db)

Sidekiq.configure_server do |config|
  # Death handler for failed jobs
  config.death_handlers << lambda { |job, ex|
    puts "FAIL #{job['class']} #{job['jid']} just died with error #{ex.message}."
  }

  config.redis = { url: redis_url }

  config.logger = Sidekiq::Logger.new($stdout)
  config.logger.formatter = Sidekiq::Logger::Formatters::Pretty.new

  # Load scheduled jobs if schedule file exists
  schedule_file = "config/schedule.yml"
  if File.exist?(schedule_file)
    Sidekiq::Cron::Job.load_from_hash YAML.safe_load(File.read(schedule_file), aliases: true)
  end

  # Set up database connections for Sidekiq workers
  config.on(:startup) do
    Rails.logger.info("Sidekiq server started")
  end

  config.on(:shutdown) do
    Rails.logger.info("Sidekiq server stopped")
  end
end

Sidekiq.configure_client do |config|
  config.redis = { url: redis_url }
end
