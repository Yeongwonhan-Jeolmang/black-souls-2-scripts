# Route Finder: its exits against the game's, the arrow and the text. Whole
# routes are walked in route_new_game_test.rb and route_open_test.rb.
require_relative '../config'
ARGV.replace([Cfg.mod('RouteFinder')]) if ARGV.empty?
require_relative 'harness'
require_relative 'route_walk'
$stdout.sync = true
UNNAMED = { "Nameless Forest" => [44, 161, 162], "Mental Ward" => [50, 176], "Mystery Maze" => [277, 279], "Crimean Nursing Graveyard" => [325] }
bad = R::ZONES.reject { |n, maps| maps.all? { |m| NAMES[m] == n || (NAMES[m].empty? && (UNNAMED[n] || []).include?(m)) } }
check "zone names are the game's own#{bad.empty? ? '' : ": #{bad.inspect}"}", bad.empty?
check "bonfires are the game's own list", R::BONFIRES == KURE::ShortMove::MOVE_LIST.map { |(n, on, _, _), (m, x, y, _)| [n, m, x, y, on] }

# Every exit, in random story states: the same place the real event leads to,
# with the event itself run up to where it takes you.
class Game_Interpreter; def command_301; @branch[@indent] = 0; end; end
srand 8
wrong = []; n = 0
R::EXITS.map(&:first).uniq.each do |m|
  3.times do |round|
    (1..1100).each { |i| $game_switches[i] = round > 0 && rand < 0.3 }
    $game_switches[20] = true
    $game_variables[38] = [100, 60, 20][round]; $game_switches[14] = false; $game_switches[15] = $game_variables[38] <= 30
    [11, 34, 41, 866, 881, 885, 888].each { |i| $game_variables[i] = round * rand(12) }
    [47, 68, 71].each { |i| round == 1 ? $game_party.gain_item($data_items[i], 1) : $game_party.lose_item($data_items[i], 9) }
    $game_map.setup(m)
    R::EXITS.each_with_index do |e, i|
      next unless e[0] == m
      x, y = e[1][e[1].size / 2]
      $game_map.refresh   # an exit before it may have changed the story
      next if e[1].size > 0 && R::EXITS.count { |o| o[0] == m && o[1] == e[1] } > 1   # menus: one exit for each choice
      ev = $game_map.events.values.find { |v| v.x == x && v.y == y && v.list && v.list.any? { |c| c.code == 201 } }
      list = ev && ev.list
      r = $game_map.region_id(x, y); call = ($game_map.instance_variable_get(:@event_call_regions) || {})[r]
      list = $data_common_events[call[0]].list if list.nil? && call
      mine = R.leads_to(i)
      n += 1
      if list.nil? || list.any? { |c| c.code == 301 }
        wrong << [m, x, y, nil, mine] if mine && ev.nil? && call.nil?
        next
      end
      to = nil
      $game_player.moveto(x, y); $game_player.set_direction(8)
      # Answers yes, and faces the door.
      play_event(list, ev ? ev.id : 0, 0, 3000) do
        if $game_player.transfer?
          to = $game_player.instance_variable_get(:@new_map_id)
          $game_player.instance_variable_set(:@transferring, false)
        end
        false
      end
      wrong << [m, x, y, to, mine] if to && to != (mine && mine[0])
    end
  end
end
check "#{n} exits lead where the game's own events go#{wrong.empty? ? '' : ": #{wrong.uniq.size} #{wrong.uniq.first(8).inspect}"}", wrong.empty? && n > 1500
(1..1100).each { |i| $game_switches[i] = false }; [11, 34, 41, 866, 881, 885, 888].each { |i| $game_variables[i] = 0 }; [47, 68, 71].each { |i| $game_party.lose_item($data_items[i], 9) }
$game_variables[38] = 100; $game_self_switches.instance_variable_set(:@data, {})

# The tests' own walk takes a shortcut where there's no region. It has to
# agree with the game about every step.
srand 9; steps = 0; wrong = []
R::REACH.keys.map(&:first).uniq.each do |m|
  $game_map.setup(m); $game_map.instance_variable_set(:@events, {}); w = $game_map.width
  60.times do
    x, y, d = rand(w), rand($game_map.height), [2, 4, 6, 8].sample
    nx, ny = $game_map.round_x_with_direction(x, d), $game_map.round_y_with_direction(y, d)
    next if !$game_map.valid?(nx, ny) || $game_map.region_id(x, y) != 0 || $game_map.region_id(nx, ny) != 0
    next if [$game_map.boat, $game_map.ship].any? { |v| v.pos_nt?(nx, ny) }
    steps += 1; $game_player.keep_region = nil
    mine = open_ways(x + y * w)[d / 2 - 1] == 1 && open_ways(nx + ny * w)[4 - d / 2] == 1
    wrong << [m, x, y, d] if mine != $game_player.passable?(x, y, d)
  end
end
check "the tests' own walk agrees with the game about #{steps} steps#{wrong.empty? ? '' : ": #{wrong.size} #{wrong.first(4).inspect}"}", wrong.empty? && steps > 5000

goto([2, 24, 57])
k = R.route([:zone, "Prostitute's Hut"])
check "a locked door is named (#{k[2].inspect})", k[0] == :closed && k[2][1, 2] == ["Brothel Street", "you need Master Key"]
k = R.route([:zone, "Nameless Forest"]); check "  and so is what a boss blocks: #{k[2][2]}", k[0] == :closed && k[2][2] == "beat the Queen of Torture Tools"
goto([9, 19, 88]); k = R.route([:zone, "Dean's Room"]); check "  and a ring you have to wear: #{k[2][2]}", k[0] == :closed && k[2][2] == "wear Edith's Ring"

open_everything
# The shortest: compare with trying every path (breadth first).
goto([2, 24, 57]); path = R.route([:zone, "Red Castle Frissel"])[1]
seen = { [2, 24, 57] => 0 }; todo = seen.keys
while (s = todo.shift)
  break if NAMES[s[0]] == "Red Castle Frissel"
  (R::REACH[s] || []).each { |e| d = R.leads_to(e[0]) or next; next if seen[d]; seen[d] = seen[s] + 1; todo << d }
end
check "Lutwidge Town to Red Castle Frissel: #{path.size} exits, #{R.names(path).join(' > ')}", path.size <= seen[s] + 2

# On the map
goto([2, 24, 57]); map_scene; $game_map.interpreter.clear
R.guide = [:zone, "Sewer"]
g = RouteGuide.new; g.update
a = g.instance_variable_get(:@arrow)
check "arrow at the edge for an exit out of sight", a.visible && a.x.between?(0, 640) && a.y.between?(0, 480)
check "line: #{g.instance_variable_get(:@drawn)}", g.instance_variable_get(:@drawn) =~ /\ASewer: \d+ exits? to go\z/
$game_message.add("x"); g.update
check "hidden while someone talks", !a.visible && !g.instance_variable_get(:@line).visible
$game_message.clear
goto([56, 23, 1]); g.update
check "arriving ends it", R.guide.nil? && g.instance_variable_get(:@drawn) == "You're there: Sewer"
f = R::BONFIRES.index { |b| b[0] == "Rabbit Hole" }
R.guide = [:f, f]; goto([53, 23, 78]); g.update
check "a bonfire is pointed at on its own map", R.guide && g.instance_variable_get(:@spot) == R.target_point([:f, f])
$game_player.moveto(50, 53); g.update
check "...until you're next to it", R.guide.nil?
goto([2, 24, 57]); $game_party.lose_item($data_items[47], 9)
R::EXITS.each { |e| e[3].each { |cs, _| cs.each { |c| $game_self_switches[[e[0], c[1], c[2]]] = false if c[0] == :self } } if e[2] == :pages }
R.guide = [:zone, "Prostitute's Hut"]; g.update; was = g.instance_variable_get(:@drawn)
looks = 0; R.singleton_class.send(:alias_method, :route_before, :route)
R.define_singleton_method(:route) { |x| looks += 1; route_before(x) }
90.times { |i| $game_switches[1090] = i.odd?; g.update }
check "other story changes don't make it search again", looks == 0
$game_party.gain_item($data_items[47], 1); 31.times { g.update }
check "a door that opens does: #{was} -> #{g.instance_variable_get(:@drawn)}", looks == 1 && was =~ /closed/ && g.instance_variable_get(:@drawn) =~ /to go/
goto([101, 21, 21]); R.guide = [:zone, "Lutwidge Town"]; $game_switches[130] = true; g.update; said = g.instance_variable_get(:@drawn)
check "from the library: #{said}", said =~ /only by bonfire, warp to Lutwidge Town/
check "saved with the game", Marshal.load(Marshal.dump($game_system)).instance_variable_get(:@route_guide) == [:zone, "Lutwidge Town"]
$game_player.reserve_transfer(2, 24, 57); $game_player.perform_transfer
check "remembers where you arrived", R.origin == [2, 24, 57]

# Elevators: the ride isn't a long walk.
goto([55, 13, 96]); near = R.from_here.map { |i, s| [R.leads_to(i) && R.leads_to(i)[0], s] }
check "elevators count as one step: #{near.inspect}", near.any? { |m, s| m == 47 && s < 60 }
R.origin = nil; $game_map.setup(2); $game_player.moveto(24, 57)
check "a save from before the mod: walks out from where you are", R.from_here.map(&:first).sort == R::REACH[[2, 24, 57]].map(&:first).sort
walks = 0; R.singleton_class.send(:alias_method, :walk_before, :walk_out)
R.define_singleton_method(:walk_out) { walks += 1; walk_before }
$game_player.moveto(24, 58); a = R.from_here; 20.times { R.from_here }
check "...walked once, not for every line of the list", walks == 1 && R.from_here == a

# The Beach of Grief floods for good: another map from then on, and what was
# behind it is gone.
$game_switches[574] = true; R.origin = nil
goto([201, 7, 38]); there = R.route([:zone, "Lutwidge Town"])[0]
goto([93, 30, 1]); beach = R.route([:zone, "Beach of Grief"])[0]; food = R.route([:zone, "Sea Turtle Restaurant"])[0]
check "the flooded beach: you can be led there and away again", there == :open && beach == :open && food == :none
into = R::EXITS.map { |e| e[2] == :pages ? e[3].map { |_, t| t } : [e[2]] }.flatten(1).compact.uniq
stuck = into.reject { |t| R::REACH[t] }.map { |t| t[0] }.uniq
check "every other place an exit leads to is known too, but for endings and scenes (#{stuck.inspect})", stuck.sort == [48, 100, 183, 199, 362, 378, 408]
$game_switches[574] = false

# A save from another version of the mod.
stale = [[:zone, "Nowhere"], [:f, 99], [:b, 999], [:what]].reject { |t| R.guide = t; g = RouteGuide.new; 35.times { g.update }; R.guide.nil? }
check "a target that isn't there anymore is dropped", stale.empty?
finish
