# Route Finder leading to the souls you dropped, and World Map marking them:
# dying with the game's own event, and walking back.
require_relative 'harness'
require_relative 'talk'
require_relative 'route_walk'
def win(s, n); s.instance_variable_get(n); end
def die(map, x, y, gold, back = [2, 32, 45])
  $game_party.gain_gold(gold - $game_party.gold)
  $game_switches[28] = true   # not the first time
  $game_variables[29], $game_variables[30], $game_variables[31] = back   # the last bonfire
  $game_map.setup(map); $game_player.moveto(x, y)
  it = Game_Interpreter.new; it.setup($data_common_events[11].list)
  map_scene
  1500.times { it.update; $game_message.clear; $game_player.perform_transfer if $game_player.transfer?; $game_player.update if $game_player.move_route_forcing; break unless it.running? }
  # Wherever that ended: on to a bonfire.
  $game_player.reserve_transfer(*back); $game_player.perform_transfer
end
set(KeepSouls, false)
fresh(2, 24, 57); $game_switches[69] = false; $game_variables[19] = 0; $game_actors[2].change_level(20, false)
check "nothing before you've died", RouteFinder.souls.nil?
RouteFinder.origin = [53, 23, 78]; die(53, 20, 60, 12_345)
check "after dying: Route Finder remembers how you got there", RouteFinder.souls == [:souls, 53, 20, 60] && RouteFinder.souls_from == [53, 23, 78]
RouteFinder.guide = RouteFinder.souls; g = RouteGuide.new; g.update
check "from Lutwidge Town: #{win(g, :@text)}", win(g, :@text) =~ /\A12,345 lost souls: /
goto([53, 23, 78]); g.update
check "  on their map: #{win(g, :@text)}", win(g, :@text) == "12,345 lost souls: on this map" && win(g, :@spot) == [20, 60]
$game_player.moveto(20, 61); g.instance_variable_set(:@map_id, nil); g.update
check "  still pointing when you stand next to them", RouteFinder.guide && win(g, :@spot) == [20, 60]
it = Game_Interpreter.new; it.setup($data_common_events[32].list); 100.times { it.update; $game_message.clear }
g.update
check "  picked up: #{win(g, :@text)}", win(g, :@text) == "You have your souls back" && RouteFinder.guide.nil? && $game_party.gold == 12_345
300.times { g.update }; check "  and the line goes away", !win(g, :@line).visible
RouteFinder.origin = nil; die(53, 20, 60, 500); RouteFinder.guide = RouteFinder.souls; RouteFinder.origin = nil; die(4, 30, 20, 700); g.update
check "dying again on the way: it leads to the new ones", RouteFinder.guide == [:souls, 4, 30, 20] && $game_variables[19] == 700
RouteFinder.guide = nil
die(53, 20, 60, 0); check "dying without souls: nothing to show", RouteFinder.souls.nil?

class Scene_MenuBase; def create_background; end; def dispose_background; end; end
fresh(2, 24, 57); sw(69); var(19, 12_345); var(21, 53); var(22, 20); var(23, 60)
SceneManager.call(Scene_WorldMap); s = SceneManager.scene; s.start; words = lambda { win(s, :@canvas).bitmap.ops.select { |o| o[0] == 'text' }.map { |o| o[5] } }
s.instance_variable_set(:@picked, 53); s.redraw; check "World Map: marked on the whole map", words.call.include?("12,345 souls")
s.open_area; s.redraw_area; check "  and on the area up close", words.call.include?("12,345 souls")
s.close_area; sw(69, false); s.redraw; check "  not once you have them", !words.call.include?("12,345 souls"); s.terminate

# Walking back: souls dropped anywhere you can walk to, from three bonfires.
fresh(2); open_everything; srand(3)
spots = Hash.new { |h, k| h[k] = [] }; RouteFinder::REACH.keys.each { |o| spots[o[0]] << o }
def step_to(t, tile)
  return next_step(t) unless RouteFinder.here?(t)
  seen = ($walked[[$game_map.map_id, [$game_player.x, $game_player.y]]] ||= flood([$game_player.x, $game_player.y]))
  seen[tile] ? :here : :wrong_part
end
DROPS = []   # [the arrival spot you came by, the tile]
spots.each do |map, list|
  (RouteFinder::SPLIT.include?(map) ? list : [list.sample]).each do |o|
    goto(o); exits = RouteFinder::EXITS.select { |e| e[0] == map }.map { |e| e[1] }.flatten(1)
    tiles = ($walked[[map, o[1, 2]]] ||= flood(o[1, 2])).keys - exits
    2.times { DROPS << [o, tiles.sample] } unless tiles.size < 5
  end
end
def drop(n)
  o, tile = DROPS[n]
  sw(69); var(19, 100); var(21, o[0]); var(22, tile[0]); var(23, tile[1]); RouteFinder.souls_from = o
  RouteFinder.souls
end
# Where every drop leads from every spot on the way. Each map is only set up
# once per spot, for all the drops whose way goes through it.
from  = [STARTS[2], STARTS[6], STARTS[20]]
after = {}; todo = {}
from.each { |b| todo[b] = (0...DROPS.size).to_a }
until todo.empty?
  at, list = todo.shift
  goto(at)
  list.each do |n|
    next if after[[at, n]]
    to = after[[at, n]] = step_to(drop(n), DROPS[n][1])
    (todo[to] ||= []) << n if to.is_a?(Array) && !after[[to, n]]
  end
end
good = 0; none = []; lost = []; drops = DROPS.size
DROPS.each_with_index do |(o, tile), n|
  from.each do |b|
    at = b; hops = 0
    while at.is_a?(Array) && hops < 60
      at = after[[at, n]]; hops += 1
    end
    at == :here ? good += 1 : [:none, :closed].include?(at) ? none << [NAMES[o[0]], b] : lost << [o, tile, b, at.is_a?(Array) ? :circles : at]
  end
end
check "#{drops} drops, from 3 bonfires each: #{good} ways walked, never to the wrong part#{lost.empty? ? '' : ": #{lost.size} " + lost.first(6).inspect}", lost.empty? && good > 500
puts "        no way on foot: #{none.map { |x| x[0] }.uniq.inspect} (#{none.size})"
finish
