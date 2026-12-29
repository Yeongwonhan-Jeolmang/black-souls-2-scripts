# Chest Finder: the built-in lists against every chest and pickup in the
# game's maps, and what the game's own events do when you take them.
require_relative '../config'
ARGV.replace([Cfg.mod('ChestFinder')]) if ARGV.empty?
require_relative 'harness'
$OWN_MAPS = true   # a screen flash in one of the events fades its colour in the map itself
F = ChestFinder
LOOKS = /\A(!Flame|!Chest|!\$_chest_\d|!\$ウィンターベル \(\d\)|死体・血・サイン|犬死体|Damage[123])\z/
GIVES = lambda { |l| l.any? { |c| ([126, 127, 128].include?(c.code) && c.parameters[1] == 0) || (c.code == 125 && c.parameters[0] == 0) } }
maps = {}
F::EVENTS.keys.each { |m| maps[m] = load_data(sprintf('Data/Map%03d.rvdata2', m)) }
listed = F::EVENTS.map { |m, (a, b)| (a + b).map { |e| [m, e] } }.flatten(1)
check "#{listed.size} chests and pickups, each one gives something when searched", listed.uniq.size == listed.size &&
  listed.all? { |m, e| maps[m].events[e].pages.any? { |p| p.trigger == 0 && p.graphic.character_name =~ LOOKS && GIVES.call(p.list) } }
bad = listed.select { |m, e| F.chest?(m, e) != maps[m].events[e].pages.any? { |p| p.graphic.character_name =~ /chest|ウィンターベル/i && GIVES.call(p.list) } }
check "chests and pickups are told apart", bad.empty?
zoned = F::ZONES.map { |_, ms| ms }.flatten
check "each map is in one zone", zoned.uniq.size == zoned.size && zoned.sort == F::EVENTS.keys.sort

# The page the game shows must agree with the mod in every story state.
srand 5
bad = []
KEYS = F::SPECIAL.merge(Hash[F::CORPSES.map { |m, l| l.map { |e| [[m, e], F::CORPSE_PAGES] } }.flatten(1)])
12.times do |n|
  $game_self_switches.instance_variable_set(:@data, {}); [69, 70, 73].each { |i| $game_party.lose_item($data_items[i], 99) }
  KEYS.each { |k, pages| pages.each { |cs, _| cs.each { |c|
    on = n > 0 && rand < 0.4
    case c[0]
    when :sw   then $game_switches[c[1]] = on
    when :var  then $game_variables[c[1]] = on ? c[2] : 0
    when :self then $game_self_switches[[k[0], k[1], c[1]]] = on
    when :item then $game_party.gain_item($data_items[c[1]], 1) if on
    end } } }
  KEYS.keys.map(&:first).uniq.each do |m|
    $game_map.setup(m)
    F.all_on(m).each do |e|
      next unless KEYS[[m, e]]
      pg = $game_map.events[e].instance_variable_get(:@page)
      real = !pg.nil? && !(pg.graphic.character_name =~ LOOKS).nil? && GIVES.call(pg.list)
      real = false if $game_self_switches[[m, e, "A"]] && F.state(m, e) == :done   # taken: what's shown afterwards doesn't matter
      bad << [m, e] if real != (F.state(m, e) == :left)
    end
  end
end
check "agrees with the pages the game shows#{bad.empty? ? '' : ": #{bad.uniq.inspect}"}", bad.empty?

# Take everything, with the game's own events.
$game_self_switches.instance_variable_set(:@data, {})
[69, 70, 73].each { |i| $game_party.lose_item($data_items[i], 99) }
(1..1100).each { |i| $game_switches[i] = false }; F::SPECIAL.values.flatten(1).each { |cs, _| cs.each { |c| $game_variables[c[1]] = 0 if c[0] == :var } }
$game_variables[38] = 100
total = F.zones.inject(0) { |s, z| s + z.left }
bad = []
F::EVENTS.keys.each do |m|
  $game_map.setup(m)
  F.left_on(m).each do |e|
    next unless F.state(m, e) == :left
    play_event($game_map.events[e].list, e)   # one of them warps you away in the middle
    bad << [m, e] unless F.state(m, e) == :done
  end
end
check "taking each of the #{total} with the game's own event ticks it off#{bad.empty? ? '' : ": #{bad.size} #{bad.first(9).inspect}"}", bad.empty? && total > 1100
z = F.zones
check "then nothing is left", z.inject(0) { |s, x| s + x.left } == 0
puts "        still to come later in the story: #{z.inject(0) { |s, x| s + x.later }}"

# Corpses and SEN
$game_self_switches.instance_variable_set(:@data, {})
m, e = F::CORPSES.first[0], F::CORPSES.first[1][0]
$game_switches[14] = true; a = F.state(m, e); $game_switches[14] = false; b = F.state(m, e)
$game_self_switches[[m, e, "B"]] = true
check "a corpse waits while your SEN is 0, and is gone once eaten", [a, b, F.state(m, e)] == [:later, :left, :gone]

# On the map
$game_self_switches.instance_variable_set(:@data, {})
$game_map.setup(5); $game_map.interpreter.clear
ev = $game_map.events[F.left_on(5)[0]]
$game_player.moveto(ev.x - 2, ev.y + 1); $game_map.update
marks = ChestMarks.new; marks.update
n = marks.instance_variable_get(:@arrows).count(&:visible)
on = F.left_on(5).map { |i| $game_map.events[i] }.count { |q| q.screen_x.between?(-16, 656) && q.screen_y.between?(16, 512) }
check "an arrow for each one on the screen (#{n})", n == on && n > 0
check "the counter counts them", marks.counter_text == "Items left: #{F.all_on(5).size}   nearest 2 right, 1 up"
$game_message.add("x"); marks.update
check "hidden while someone talks", marks.instance_variable_get(:@arrows).none?(&:visible) && !marks.instance_variable_get(:@counter).visible
$game_message.clear
F.left_on(5).each { |i| $game_self_switches[[5, i, "A"]] = true }
ChestMarks::RECHECK.times { marks.update }
check "says so when a map is finished", marks.counter_text == "All items found here"
ChestMarks::ALL_DONE.times { marks.update }
check "and then goes away", marks.counter_text == ""

# The Chaos Dungeon: the chests of a floor, with its own events
$game_map.setup(207)
six = F.dungeon_chests
check "a floor has #{six.size} chests, none there yet", six.size == 6 && F.left_on(207).empty? && F.zones.none? { |x| x.here }
(665..667).each { |i| $game_switches[i] = true }
check "  the ones that are there count", F.left_on(207).size == 3
marks = ChestMarks.new; marks.update; check "  on the counter too: #{marks.counter_text}", marks.counter_text.start_with?("Items left: 3")
id = six.key(0); $game_switches[846] = true
check "  one that turned into a Mimic is red", marks.kind($game_map.events[id]) == :mimic && marks.kind($game_map.events[six.key(1)]) == :chest
$game_switches[781] = true; check "  and done once it's beaten", F.left_on(207).size == 2
$game_map.setup(5); check "  back in town as before", F.dungeon?(5) == false && F.all_on(5).size == F::EVENTS[5].flatten.size
longest = "Items left: 99   nearest 199 right, 199 down"
b = Bitmap.new(1, 1); b.font.size = 20
check "the counter has room for its longest text", b.text_size(longest).width + 16 <= ChestMarks::WIDTH

fl = [26, 27, 252].map { |m| $game_switches[574] = false; a = ChestFinder.left_on(m).size; $game_switches[574] = true; [a, ChestFinder.left_on(m).size] }
$game_switches[574] = false
check "what the flood took isn't counted as left (#{fl.inspect})", fl.any? { |a, _| a > 0 } && fl.all? { |_, b| b == 0 }
finish
