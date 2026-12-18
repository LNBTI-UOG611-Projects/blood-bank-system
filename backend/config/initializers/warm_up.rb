# Development only: do the slow first-time work while the server STARTS,
# not during the first login (which then timed out with "Cannot reach the server").
#   1. Load all app code now (normally loaded lazily on the first request).
#   2. Open the database connection to Supabase now and keep it in the pool,
#      so the first request reuses it instead of waiting for a new SSL connection.
if Rails.env.development? && defined?(Rails::Server)
  Rails.application.config.after_initialize do
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    Rails.application.eager_load!
    ActiveRecord::Base.with_connection { |conn| conn.execute("SELECT 1") }
    ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000).round
    puts "=> Warm-up done: code loaded and database connected (#{ms} ms)"
  rescue StandardError => e
    # Never stop the server here; the health check will show the real problem
    puts "=> Warm-up skipped: #{e.class}: #{e.message.lines.first}"
  end
end
