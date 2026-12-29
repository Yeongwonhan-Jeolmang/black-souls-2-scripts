# Route Finder at the start of the game: follow the routes from every bonfire
# to every zone, through exits you can really walk to.
require_relative '../config'
ARGV.replace([Cfg.mod('RouteFinder')]) if ARGV.empty?
require_relative 'harness'
require_relative 'route_walk'

$game_variables[38] = 100
closed = 0; none = Hash.new(0); bad = []; n = 0
follow_all(STARTS, R::ZONES.map { |z, _| [:zone, z] }).each do |s, t, r|
  n += 1
  case r
  when Integer then nil
  when :closed then closed += 1
  when :none   then none[t[1]] += 1
  else bad << [NAMES[s[0]], t[1], r]
  end
end
check "new game: #{n - closed} routes walked to the end, #{closed} are closed#{bad.empty? ? '' : ": #{bad.size} #{bad.first(5).inspect}"}", bad.empty? && closed > 40
puts "        no way at all from some bonfires: #{none.inspect}"
finish
