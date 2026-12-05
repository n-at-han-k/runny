MRuby::Gem::Specification.new('mruby-runny') do |spec|
  spec.license = 'MIT'
  spec.author  = 'you'
  spec.summary = 'Runny: lightweight runtime APIs (serve/cron/sockets/ws) for a custom mruby binary'

  spec.add_dependency 'mruby-time'
  spec.add_dependency 'mruby-chronic'
end
