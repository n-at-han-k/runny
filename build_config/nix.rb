MRuby::Build.new do |conf|
  # Nix scaffold build config (real file in repo)
  conf.toolchain

  # Use default gem box
  conf.gembox 'default'

  # Enable tests (adjust as needed)
  conf.enable_test

  # Example customizations:
  # conf.cc do |cc|
  #   cc.defines << 'MRB_USE_DEBUG_HOOK'
  # end
  # conf.linker do |linker|
  #   # linker.libraries << 'm'
  # end
end
