MRuby::Build.new do |conf|
  # Runny custom build config (scaffold)
  conf.toolchain

  # Start from default toolchain/gembox, then trim/add as needed.
  conf.gembox 'default'

  # Core networking-related gems are often in default or added explicitly.
  # Uncomment/add depending on what your gembox provides:
  # conf.gem core: 'mruby-io'
  # conf.gem core: 'mruby-socket'
  # conf.gem core: 'mruby-pack'

  # Your bundled Runny APIs
  conf.gem core: 'mruby-runny'

  # Optional: strip extra bins to slim the binary
  # conf.gems.delete 'mruby-bin-mirb'
  # conf.gems.delete 'mruby-bin-mrdb'

  conf.enable_test
end
