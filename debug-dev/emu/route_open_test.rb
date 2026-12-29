# Route Finder with every door open: from every bonfire to every zone, bonfire
# and boss, through exits you can really walk to.
require_relative '../config'
ARGV.replace([Cfg.mod('RouteFinder')]) if ARGV.empty?
require_relative 'harness'
require_relative 'route_walk'

open_everything
shut = R::EXITS.each_index.select { |i| R::EXITS[i][2] == :pages && R.leads_to(i).nil? }
puts "        exits still closed: #{shut.map { |i| [R::EXITS[i][0], R::EXITS[i][1][0]] }.inspect}"
bad = []; far = 0; none = Hash.new { |h, k| h[k] = [] }
targets = R::ZONES.map { |z, _| [:zone, z] } + (0...R::BONFIRES.size).map { |i| [:f, i] } + (0...R::BOSSES.size).map { |i| [:b, i] }
follow_all(STARTS, targets).each do |s, t, r|
  (none[R.target_name(t)] |= [NAMES[s[0]]]; next) if r == :none
  r.is_a?(Integer) ? far = [far, r].max : bad << [NAMES[s[0]], R.target_name(t), r]
end
SPECIAL = ["Backyard", "Giant House", "Lovecraft Cinema"]   # only at 0 SEN, or on a date
odd = bad.reject { |b| b[2] == :closed && SPECIAL.include?(b[1]) }
check "everything opened: all routes from #{STARTS.size} bonfires arrive (longest #{far} exits)#{odd.empty? ? '' : ": #{odd.size} #{odd.uniq { |b| b[1, 2] }.first(12).inspect}"}", odd.empty?
goto(STARTS[2]); k = R.route([:zone, "Backyard"])
check "the Backyard says what it takes: #{k[2].inspect}", k[0] == :closed && k[2][2] == "your SEN has to be 0"
from = none.select { |_, l| l.size >= STARTS.size - 4 }.keys
puts "        only by bonfire: #{from.inspect}"
puts "        one-way: #{(none.keys - from).map { |k| [k, none[k].size] }.inspect}"
finish
