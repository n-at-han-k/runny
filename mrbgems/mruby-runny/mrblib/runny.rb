module Runny
  VERSION = "0.0.0-scaffold"

  # ------------------------------------------------------------
  # Cron (Bun.cron-inspired)
  # ------------------------------------------------------------
  module Cron
    class Error < StandardError; end

    NICKNAMES = {
      "@yearly"   => "0 0 1 1 *",
      "@annually" => "0 0 1 1 *",
      "@monthly"  => "0 0 1 * *",
      "@weekly"   => "0 0 * * 0",
      "@daily"    => "0 0 * * *",
      "@midnight" => "0 0 * * *",
      "@hourly"   => "0 * * * *"
    }

    MONTH_NAMES = {
      "jan" => 1, "feb" => 2, "mar" => 3, "apr" => 4, "may" => 5, "jun" => 6,
      "jul" => 7, "aug" => 8, "sep" => 9, "oct" => 10, "nov" => 11, "dec" => 12
    }

    DOW_NAMES = {
      "sun" => 0, "mon" => 1, "tue" => 2, "wed" => 3, "thu" => 4, "fri" => 5, "sat" => 6
    }

    class Expression
      attr_reader :source, :minutes, :hours, :days_of_month, :months, :days_of_week
      attr_reader :dom_restricted, :dow_restricted

      def initialize(source)
        @source = source.to_s.strip
        expr = NICKNAMES[@source.downcase] || @source
        parts = expr.split(/\s+/)
        raise Error, "Invalid cron expression #{source.inspect}: expected 5 fields" unless parts.length == 5

        @minutes = parse_field(parts[0], 0, 59, {})
        @hours   = parse_field(parts[1], 0, 23, {})
        @dom_restricted = !(parts[2] == "*")
        @dow_restricted = !(parts[4] == "*")
        @days_of_month = parse_field(parts[2], 1, 31, {})
        @months = parse_field(parts[3], 1, 12, MONTH_NAMES)
        @days_of_week = parse_dow(parts[4])
      end

      def next_time(from = Time.now)
        t = from.is_a?(Time) ? from : Time.at(from.to_i)
        # start at next minute boundary
        t = Time.local(t.year, t.month, t.day, t.hour, t.min, 0) + 60

        limit = t + (366 * 8) * 24 * 3600 # 8 years, like Bun
        while t <= limit
          unless month_match?(t.month)
            t = advance_month(t)
            next
          end
          unless day_match?(t)
            t = advance_day(t)
            next
          end
          unless @hours.include?(t.hour)
            t = advance_hour(t)
            next
          end
          unless @minutes.include?(t.min)
            t = advance_minute(t)
            next
          end
          return t
        end
        nil
      end

      def match_time?(t)
        return false unless @minutes.include?(t.min)
        return false unless @hours.include?(t.hour)
        return false unless month_match?(t.month)
        day_match?(t)
      end

      private

      def month_match?(m)
        @months.include?(m)
      end

      def day_match?(t)
        dom_ok = @days_of_month.include?(t.day)
        dow = t.wday # 0=Sunday
        dow_ok = @days_of_week.include?(dow)
        if @dom_restricted && @dow_restricted
          dom_ok || dow_ok # POSIX OR semantics (matches Bun)
        elsif @dom_restricted
          dom_ok
        elsif @dow_restricted
          dow_ok
        else
          true
        end
      end

      def parse_dow(field)
        values = parse_field(field, 0, 7, DOW_NAMES)
        mapped = {}
        values.keys.each do |v|
          vv = v == 7 ? 0 : v
          mapped[vv] = true
        end
        mapped
      end

      def parse_field(field, min, max, names)
        out = {}
        field.split(",").each do |part|
          part = part.strip
          raise Error, "Invalid cron field #{field.inspect}" if part.empty?
          step = 1
          range_part = part
          if part.include?("/")
            range_part, step_s = part.split("/", 2)
            step = step_s.to_s.to_i
            raise Error, "Invalid step in #{field.inspect}" if step <= 0 || step_s.to_s.strip != step.to_s
          end

          if range_part == "*"
            start_v = min
            end_v = max
          elsif range_part.include?("-")
            a, b = range_part.split("-", 2)
            start_v = parse_value(a, names)
            end_v = parse_value(b, names)
          else
            v = parse_value(range_part, names)
            if part.include?("/")
              start_v = v
              end_v = max
            else
              start_v = v
              end_v = v
            end
          end

          raise Error, "Value out of range in #{field.inspect}" if start_v < min || end_v > max || start_v > end_v
          v = start_v
          while v <= end_v
            out[v] = true
            v += step
          end
        end
        out
      end

      def parse_value(token, names)
        t = token.to_s.strip.downcase
        return names[t] if names.key?(t)
        # allow full month/day names
        if names == MONTH_NAMES
          MONTH_NAMES.each { |k, v| return v if t.length >= 3 && k.start_with?(t[0,3]) && t.start_with?(k[0, t.length]) }
          # also allow exact/long names
          long = {
            "january"=>1,"february"=>2,"march"=>3,"april"=>4,"june"=>6,
            "july"=>7,"august"=>8,"september"=>9,"october"=>10,"november"=>11,"december"=>12
          }
          return long[t] if long.key?(t)
        elsif names == DOW_NAMES
          long = {
            "sunday"=>0,"monday"=>1,"tuesday"=>2,"wednesday"=>3,"thursday"=>4,"friday"=>5,"saturday"=>6
          }
          return long[t] if long.key?(t)
          DOW_NAMES.each { |k, v| return v if t.length >= 3 && k == t[0,3] }
        end
        raise Error, "Invalid cron token #{token.inspect}" unless t =~ /\A\d+\z/
        t.to_i
      end

      def advance_month(t)
        # move to first day of next month at 00:00
        year = t.year
        month = t.month + 1
        if month > 12
          month = 1
          year += 1
        end
        Time.local(year, month, 1, 0, 0, 0)
      end

      def advance_day(t)
        Time.local(t.year, t.month, t.day, 0, 0, 0) + 24 * 3600
      end

      def advance_hour(t)
        Time.local(t.year, t.month, t.day, t.hour, 0, 0) + 3600
      end

      def advance_minute(t)
        Time.local(t.year, t.month, t.day, t.hour, t.min, 0) + 60
      end
    end

    class Job
      attr_reader :cron, :timezone, :next_fire_at, :last_fired_at, :handler

      def initialize(expression, timezone: nil, &handler)
        raise ArgumentError, "Runny.cron requires a block handler" unless block_given?
        @cron = expression.to_s
        @timezone = timezone
        @handler = handler
        @stopped = false
        @ref = true
        @running = false
        @last_fired_at = nil
        @expression = Expression.new(@cron)
        @next_fire_at = @expression.next_time(Time.now)
        Cron.register(self)
      end

      def stop
        @stopped = true
        self
      end

      def start
        @stopped = false
        @next_fire_at ||= @expression.next_time(Time.now)
        self
      end

      def ref
        @ref = true
        self
      end

      def unref
        @ref = false
        self
      end

      def running?
        !@stopped
      end

      def ref?
        @ref
      end

      def stopped?
        @stopped
      end

      def due?(now = Time.now)
        return false if @stopped
        return false unless @next_fire_at
        now >= @next_fire_at
      end

      # Fire once if due. No-overlap: skips if already running.
      def tick(now = Time.now)
        return false unless due?(now)
        fire(now)
        true
      end

      def fire(now = Time.now)
        return nil if @stopped || @running
        @running = true
        begin
          @last_fired_at = now
          # compute next fire only after handler settles (no-overlap), like Bun
          begin
            @handler.call(self)
          rescue Exception => e
            # Match Bun behavior: errors are surfaced but job keeps running.
            $stderr.puts "[Runny.cron] job error: #{e.class}: #{e.message}"
          end
          @next_fire_at = @expression.next_time(Time.now)
        ensure
          @running = false
        end
        self
      end

      # Allow manual triggering (useful for tests)
      def call(*args)
        @handler.call(*args)
      end

      def dispose
        stop
      end
    end

    class << self
      def jobs
        @jobs ||= []
      end

      def register(job)
        jobs << job
        job
      end

      def unregister(job)
        jobs.delete(job)
      end

      def clear!
        @jobs = []
      end

      # Parse a cron expression and return the next matching Time (or nil).
      # Matches Bun.cron.parse(expression, relativeDate?, options?)
      def parse(expression, relative_date = nil, tz: nil)
        rel = relative_date || Time.now
        rel = Time.at(rel) if rel.is_a?(Numeric)
        Expression.new(expression).next_time(rel)
      end

      # Schedule an in-process cron job (Bun.cron(schedule, handler) equivalent).
      def schedule(expression, tz: nil, &handler)
        # Natural-language fallback via Chronic when not a cron expression.
        if !cron_expression?(expression)
          return schedule_natural(expression, tz: tz, &handler)
        end
        Job.new(expression, timezone: tz, &handler)
      end

      def cron_expression?(expression)
        s = expression.to_s.strip
        return true if NICKNAMES.key?(s.downcase)
        parts = s.split(/\s+/)
        return false unless parts.length == 5
        # basic sanity: each part looks cron-ish
        parts.all? { |p| p =~ /\A[\d\*\/\-,A-Za-z]+\z/ }
      end

      # Tick all registered jobs once.
      def tick(now = Time.now)
        fired = []
        jobs.each do |job|
          begin
            fired << job if job.tick(now)
          rescue Exception => e
            $stderr.puts "[Runny.cron] tick error: #{e.class}: #{e.message}"
          end
        end
        fired
      end

      # Simple blocking scheduler loop.
      # interval: seconds between checks (default 1). Runs until no jobs are running.
      def start(interval: 1)
        loop do
          live = jobs.select(&:running?)
          break if live.empty?
          tick(Time.now)
          sleep interval
        end
        nil
      end

      # Natural-language one-shot schedule using Chronic.
      # Useful because Chronic is vendored; Bun.cron doesn't accept NL, but Runny can.
      def schedule_natural(text, tz: nil, &handler)
        raise ArgumentError, "Runny.cron requires a block handler" unless block_given?
        t = nil
        begin
          t = Chronic.parse(text.to_s, :context => :future) if Object.const_defined?(:Chronic)
        rescue Exception
          t = nil
        end
        raise Error, "Invalid cron expression or unparseable schedule: #{text.inspect}" unless t
        # Wrap as a one-shot job-like object
        job = NaturalJob.new(text.to_s, t, timezone: tz, &handler)
        register(job)
        job
      end
    end

    # One-shot natural-language job (powered by Chronic).
    class NaturalJob
      attr_reader :cron, :timezone, :next_fire_at, :last_fired_at

      def initialize(text, fire_at, timezone: nil, &handler)
        @cron = text
        @timezone = timezone
        @next_fire_at = fire_at
        @handler = handler
        @stopped = false
        @ref = true
        @running = false
        @last_fired_at = nil
      end

      def stop; @stopped = true; self; end
      def start; @stopped = false; self; end
      def ref; @ref = true; self; end
      def unref; @ref = false; self; end
      def running?; !@stopped && !@next_fire_at.nil?; end
      def ref?; @ref; end
      def stopped?; @stopped; end

      def due?(now = Time.now)
        return false if @stopped || @next_fire_at.nil?
        now >= @next_fire_at
      end

      def tick(now = Time.now)
        return false unless due?(now)
        fire(now)
        true
      end

      def fire(now = Time.now)
        return nil if @stopped || @running || @next_fire_at.nil?
        @running = true
        begin
          @last_fired_at = now
          begin
            @handler.call(self)
          rescue Exception => e
            $stderr.puts "[Runny.cron] job error: #{e.class}: #{e.message}"
          end
          @next_fire_at = nil # one-shot
          @stopped = true
        ensure
          @running = false
        end
        self
      end

      def call(*args)
        @handler.call(*args)
      end

      def dispose
        stop
      end
    end
  end

  # Bun.cron-like entry point.
  #
  #   job = Runny.cron("*/5 * * * *") { ... }          # in-process cron job
  #   job = Runny.cron("0 9 * * MON-FRI") { ... }      # weekdays 9am
  #   job.stop / job.ref / job.unref / job.cron
  #
  #   Runny.cron.parse("*/15 * * * *")                  # => next Time
  #   Runny.cron.parse("0 9 * * *", Time.now, tz: "UTC")
  #
  # Also accepts natural-language schedules via Chronic (one-shot):
  #   Runny.cron("tomorrow at 5pm") { ... }
  #
  def self.cron(expression = nil, relative_date = nil, tz: nil, &handler)
    # Runny.cron.parse(...) support: `Runny.cron.parse(...)` calls cron() with no args
    if expression.nil? && !block_given?
      return Cron
    end

    # Handle Bun-style: Bun.cron.parse(expr, relativeDate, {tz:..}) in JS maps oddly;
    # in Ruby we support: Runny.cron.parse(expr, relative_date, tz: "UTC")
    # Also support: Runny.cron(expr, tz: "UTC") { }
    if !block_given? && !expression.nil?
      # treat as parse-like convenience: Runny.cron("*/5 * * * *") => next time
      # (but only when no block given) - handy shorthand
      return Cron.parse(expression, relative_date, tz: tz)
    end

    Cron.schedule(expression, tz: tz, &handler)
  end

  # Convenience: parse cron/natural language to next Time.
  def self.parse_cron(expression, relative_date = nil, tz: nil)
    Cron.parse(expression, relative_date, tz: tz)
  end

  # ------------------------------------------------------------
  # HTTP server (Bun.serve-inspired stub)
  # ------------------------------------------------------------
  def self.serve(port: 3000, hostname: "0.0.0.0", &handler)
    raise ArgumentError, "Runny.serve requires a block handler" unless block_given?
    puts "[Runny.serve] scaffold: would listen on #{hostname}:#{port}"
    puts "[Runny.serve] handler registered (not yet implemented)"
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
