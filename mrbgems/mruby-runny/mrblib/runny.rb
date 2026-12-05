module Runny
  VERSION = "0.0.0-scaffold"

  # HTTP server (Bun.serve-inspired stub)
  def self.serve(port: 3000, hostname: "0.0.0.0", &handler)
    raise ArgumentError, "Runny.serve requires a block handler" unless block_given?
    puts "[Runny.serve] scaffold: would listen on #{hostname}:#{port}"
    puts "[Runny.serve] handler registered (not yet implemented)"
    nil
  end

  # Cron: supports basic 5-field cron "min hour dom month dow" (UTC/local depends on impl).
  # Natural-language parsing via Chronic is not yet integrated (Chronic is CRuby-heavy; see notes).
  # Example: Runny.cron("*/5 * * * *") { puts "tick" }
  def self.cron(schedule, &job)
    raise ArgumentError, "Runny.cron requires a block job" unless block_given?
    if schedule.is_a?(String) && schedule.strip =~ /^\S+\s+\S+\s+\S+\s+\S+\s+\S+$/
      puts "[Runny.cron] registered cron expression: #{schedule.inspect}"
    else
      # Placeholder for natural language (Chronic) — not implemented in mruby yet
      puts "[Runny.cron] registered schedule (nl/other): #{schedule.inspect} (Chronic integration TODO)"
    end
    puts "[Runny.cron] job registered (scheduler loop not yet implemented in this scaffold)"
    nil
  end

  # TCP sockets (stubs)
  def self.listen(port, host: "0.0.0.0", &on_connection)
    raise ArgumentError, "Runny.listen requires a block" unless block_given?
    puts "[Runny.listen] scaffold: would listen on #{host}:#{port}"
    nil
  end

  def self.connect(host, port, &on_connect)
    raise ArgumentError, "Runny.connect requires a block" unless block_given?
    puts "[Runny.connect] scaffold: would connect to #{host}:#{port}"
    nil
  end

  # WebSocket (stub)
  module WS
    def self.serve(port: 8080, host: "0.0.0.0", &block)
      raise ArgumentError, "Runny::WS.serve requires a block" unless block_given?
      puts "[Runny::WS.serve] scaffold: would listen on #{host}:#{port}"
      nil
    end
  end
end
