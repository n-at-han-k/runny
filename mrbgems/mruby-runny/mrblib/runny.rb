module Runny
  VERSION = "0.0.0-scaffold"

  # HTTP server (Bun.serve-inspired stub)
  # Example (target API shape to refine):
  #   Runny.serve(port: 3000) do |req|
  #     { status: 200, body: "hello" }
  #   end
  def self.serve(port: 3000, hostname: "0.0.0.0", &handler)
    raise ArgumentError, "Runny.serve requires a block handler" unless block_given?
    # TODO: implement with mruby-socket/mruby-http style or custom C
    puts "[Runny.serve] scaffold: would listen on #{hostname}:#{port}"
    puts "[Runny.serve] handler registered (not yet implemented)"
    nil
  end

  # Cron jobs (ease-of-use inspired by Bun/cron). Natural language parsing:
  # consider integrating a mruby-friendly parser or a port of Chronic later.
  # Example target:
  #   Runny.cron("every day at 3pm") { do_work }
  #   Runny.cron("*/5 * * * *") { do_work }  # cron expr fallback
  def self.cron(schedule, &job)
    raise ArgumentError, "Runny.cron requires a block job" unless block_given?
    # TODO: parse schedule (chronic-like or cron syntax) and schedule loop/thread/model
    puts "[Runny.cron] scaffold: schedule=#{schedule.inspect}"
    puts "[Runny.cron] job registered (not yet implemented)"
    nil
  end

  # TCP sockets
  def self.listen(port, host: "0.0.0.0", &on_connection)
    raise ArgumentError, "Runny.listen requires a block" unless block_given?
    # TODO: implement via mruby-socket
    puts "[Runny.listen] scaffold: would listen on #{host}:#{port}"
    nil
  end

  def self.connect(host, port, &on_connect)
    raise ArgumentError, "Runny.connect requires a block" unless block_given?
    # TODO: implement via mruby-socket
    puts "[Runny.connect] scaffold: would connect to #{host}:#{port}"
    nil
  end

  # WebSocket (stub) — many mruby setups need a gem/addon; outline target API
  module WS
    # Runny::WS.serve(port: 8080) { |ws| ... }
    def self.serve(port: 8080, host: "0.0.0.0", &block)
      raise ArgumentError, "Runny::WS.serve requires a block" unless block_given?
      puts "[Runny::WS.serve] scaffold: would listen on #{host}:#{port}"
      nil
    end
  end
end
