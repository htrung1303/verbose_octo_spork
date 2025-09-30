# frozen_string_literal: true

require "connection_pool"

Redis::Objects.redis = ConnectionPool.new(
  size: ENV.fetch("RAILS_MAX_THREADS", 5),
  timeout: 1
) { Redis.new(url: URI.join(ENV.fetch("REDIS_URL"), Settings.redis.cache_db)) }
