MRuby::Gem::Specification.new('mruby-chronic') do |spec|
  spec.license = 'MIT'
  spec.authors = ['Tom Preston-Werner', 'Lee Jarvis']
  spec.summary = 'Chronic natural language date/time parser (vendored for mruby)'

  # Provides Time parsing helpers used by Runny.cron
  spec.add_dependency 'mruby-time'
  spec.add_dependency 'mruby-string-ext'
  spec.add_dependency 'mruby-array-ext'
  spec.add_dependency 'mruby-enum-ext'
  spec.add_dependency 'mruby-object-ext'
  spec.add_dependency 'mruby-numeric-ext'
  spec.add_dependency 'mruby-symbol-ext'
end
