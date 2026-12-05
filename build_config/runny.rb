MRuby::Build.new do |conf|
  # Runny custom build config (scaffold)
  conf.toolchain

  # Start from default toolchain/gembox, then trim/add as needed.
  conf.gembox 'default'

  # Core gems that Runny.cron relies on
  conf.gem core: 'mruby-time'
  conf.gem core: 'mruby-sprintf'
  conf.gem core: 'mruby-catch'
  conf.gem core: 'mruby-enumerator'

  # Regexp engine (required by Chronic)
  conf.gem core: 'mruby-regexp-pcre'

  # Vendored Chronic (natural language date/time parsing)
  conf.gem core: 'mruby-chronic'

  # Your bundled Runny APIs
  conf.gem core: 'mruby-runny'

  # Optional: strip extra bins to slim the binary
  # conf.gems.delete 'mruby-bin-mirb'
  # conf.gems.delete 'mruby-bin-mrdb'

  conf.enable_test
end
