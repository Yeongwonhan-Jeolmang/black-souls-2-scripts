# Does all the text in the mods' screens fit? Widths are measured from the
# game's own font. The engine squeezes text that is too wide; up to 5% isn't
# noticeable, anything more is reported (20% for the longest item names).
require_relative 'harness'
KURE::ShortMove::MOVE_LIST.each { |m| $game_switches[m[0][1]] = true }
$game_party.gain_gold(99_999_999)
def tight(label)
  w = $WINDOWS.reject(&:disposed?).select { |x| x.contents }
  bad = w.map { |x| x.contents.ops.select { |o| o[0] == 'text' && o[5].strip.size > 0 && o[11] > o[3] * 1.05 }.map { |o| "#{o[5]} (#{o[11]} in #{o[3]})" } }.flatten.uniq
  off = w.select { |x| x.visible && (x.x < 0 || x.y < 0 || x.x + x.width > 640 || x.y + x.height > 480) }
  check "#{label}: text fits#{bad.empty? ? '' : ': ' + bad.first(6).join(' | ')}", bad.empty?
  check "#{label}: windows are on screen", off.empty?
  # What's drawn past the bottom of a window's picture never shows up.
  cut = w.map { |x| x.contents.ops.select { |o| o[0] == 'text' && o[5].strip.size > 0 && o[2] + o[4] > x.contents.height }.map { |o| "#{x.class}: #{o[5]}" } }.flatten
  check "#{label}: nothing is cut off at the bottom#{cut.empty? ? '' : ': ' + cut.first(4).join(' | ')}", cut.empty?
end
def open_scene(klass)
  $WINDOWS.clear; map_scene; SceneManager.call(klass); s = SceneManager.scene
  s.prepare(BonfireTeleport.destinations) if s.respond_to?(:prepare) && klass != Scene_ModMenu
  s.start; s
end
s = open_scene(Scene_ModMenu); tight("Mod Menu")
l = s.instance_variable_get(:@list)
ModMenu.entries.each_with_index { |e, i| l.select(i); tight("Mod Menu help, #{e.label}") }
ModMenu.entries.each_with_index { |e, i| next if e.options.empty?; l.select(i); s.on_options; o = s.instance_variable_get(:@options); e.options.each_index { |k| o.select(k); tight("options of #{e.label}") }; s.on_options_close }
s = open_scene(Scene_BonfireTeleport); tight("Bonfire Teleport")

# Every line the trackers can show, in many states of the story.
srand 6
fits = lambda { |klass, what| $WINDOWS.select { |w| !w.disposed? && w.contents }.each { |w| w.contents.ops.each { |o|
  next unless o[0] == 'text' && o[5].strip.size > 0
  ($BAD[klass] ||= {})["#{what}: #{o[5]} (#{o[11]} in #{o[3]})"] = 1 if o[11] > o[3] * 1.05
  ($BAD[klass] ||= {})["#{what}: #{o[5]} is cut off"] = 1 if o[2] + o[4] > w.contents.height } } }
$BAD = {}
was = $game_switches.instance_variable_get(:@data).dup
12.times do |n|
  (100..1050).each { |i| $game_switches[i] = n > 0 && rand < [0.05, 0.3, 0.7][n % 3] }
  [11, 34, 60, 66, 67, 68, 69, 70, 71, 72, 74, 75, 81, 88, 100].each { |i| $game_variables[i] = n == 0 ? 0 : rand(13) }
  $game_variables[38] = [100, 0, 30][n % 3]; $game_switches[14] = n % 3 == 1; $game_switches[20] = false
  s = open_scene(Scene_QuestTracker); w = s.instance_variable_get(:@list_window)
  tabs = QuestTracker::TABS.map { |label, t| [label, QuestTracker.rows(t)] }
  tabs << ["Every warning", QuestTracker::WARNINGS.map { |x| [x.title, "Later", :plain, x.text] }] if n == 0
  tabs.each do |label, rows|
    w.instance_variable_set(:@rows, rows); w.create_contents; w.refresh
    rows.each_index { |k| w.select(k); w.update_help; fits.call(:quest, label) }
  end
  s = open_scene(Scene_BossTracker); w = s.instance_variable_get(:@list_window)
  BossTracker::BOSSES.each { |page, bosses| w.bosses = bosses; bosses.each_index { |k| w.select(k); w.update_help; fits.call(:boss, bosses[k].name) } }
  s = open_scene(Scene_EndingTracker); w = s.instance_variable_get(:@list_window)
  w.item_max.times { |k| w.select(k); fits.call(:ending, "line #{k + 1}") }
end
$game_switches.instance_variable_set(:@data, was); $game_variables[38] = 100; $game_variables[60] = 0
{ :quest => "Quest Tracker", :boss => "Boss Tracker", :ending => "Ending Tracker" }.each do |k, name|
  bad = ($BAD[k] || {}).keys
  check "#{name}: every line fits in 12 states of the story#{bad.empty? ? '' : ": #{bad.size} " + bad.first(8).join(' | ')}", bad.empty?
end
s = open_scene(Scene_ChestFinder); tight("Chest Finder")
w = s.instance_variable_get(:@list_window)
w.item_max.times { |k| w.select(k); w.update_help; tight("Chest Finder line #{k + 1}") }
$game_map.setup(2); $game_player.moveto(24, 57); RouteFinder.origin = nil
s = open_scene(Scene_RouteFinder); w = s.instance_variable_get(:@list_window); pg = s.instance_variable_get(:@pages_window)
[:zone, :f, :b].each do |page|
  pg.select_symbol(page); s.show; tight("Route Finder, #{page}")
  w.item_max.times { |k| w.select(k); w.update_help; tight("Route Finder #{RouteFinder.target_name(w.target)}")
    d = s.instance_variable_get(:@details_window); check "Route Finder #{RouteFinder.target_name(w.target)}: details too long", false if d.instance_variable_get(:@line_y) > d.contents_height }
end
# From a bonfire you can't walk back from, there's more to say.
$game_map.setup(101); $game_player.moveto(21, 21); $game_switches[130] = true
s = open_scene(Scene_RouteFinder); w = s.instance_variable_get(:@list_window)
w.item_max.times { |k| w.select(k); w.update_help; tight("Route Finder #{RouteFinder.target_name(w.target)}, from the library") }
$game_map.setup(2); $game_player.moveto(24, 57)
s = open_scene(Scene_WorldMap)
bad = WorldMap.shown.map { |id|
  s.instance_variable_set(:@picked, id); s.redraw
  s.instance_variable_get(:@bars).bitmap.ops.select { |o| o[0] == 'text' && o[11] > o[3] * 1.05 }.map { |o| o[5] }
}.flatten.uniq
check "World Map: text fits#{bad.empty? ? '' : ': ' + bad.join(' | ')}", bad.empty?
MessageBacklog.log.clear; MessageBacklog.add(:say, "Duchess Margaret von Tyrol", ["A line " * 30], "", 0); MessageBacklog.add(:choice, nil, ["Yes"], "", 0)
names = $data_weapons.compact.select { |x| !x.name.empty? && $game_party.members[0].equippable?(x) }.sort_by { |x| -x.name.size }
rings = $data_armors.compact.select { |x| x.etype_id == 4 && !x.name.empty? }.sort_by { |x| -x.name.size }
$data_skills.compact.select { |x| x.stype_id == 1 && x.name.size > 0 }.each { |x| Loadouts.hero.learn_skill(x.id) }
5.times { |i| Loadouts.sets[i] = { :gear => [[:w, names[i].id]] + [1, 2, 3].map { |k| [:a, $data_armors.compact.select { |x| x.etype_id == k && !x.name.empty? }.sort_by { |x| -x.name.size }[i].id] } + rings[i * 4, 4].map { |r| [:a, r.id] }, :hide => [] } }
s = open_scene(Scene_ModMenu); l = s.instance_variable_get(:@list)
ModSettings.set(:mm_preset_1, ModMenu.now(ModMenu.entries)); ModSettings.set(:mm_preset_undo, ModMenu.now(ModMenu.entries))
(ModMenu::GROUPS.size + 2).times { s.turn(1); l.item_max.times { |i| l.select(i); tight("Mod Menu page #{s.instance_variable_get(:@page)}, #{l.entry.label}") } }
l.select(l.entries.index { |e| e.label == "My preset 1" }); s.on_options; tight("Mod Menu, own preset"); s.on_options_close
$game_system.instance_variable_set(:@route_guide, [:item, 2, 26, 5, 5]); $game_switches[69] = true; $game_variables[19] = 9_999_999; $game_variables[21] = 325; $game_variables[22] = $game_variables[23] = 5
s = open_scene(Scene_RouteFinder); tight("Route Finder with every page")
s.instance_variable_get(:@pages_window).select_symbol(:souls); s.show; tight("Route Finder, lost souls"); RouteFinder.guide = nil; $game_switches[69] = false
ShopAnywhere::SELLERS.each { |x| ShopAnywhere.log[x.name] = true }
$game_switches[51] = $game_switches[176] = true; $game_variables[11] = 12; $game_self_switches[[101, 9, "A"]] = true
s = open_scene(Scene_ShopAnywhere); w = s.instance_variable_get(:@list_window)
check "Shop Anywhere: every seller listed, and the row to find an item", w.item_max == ShopAnywhere::SELLERS.size + 1
w.item_max.times { |i| w.select(i); s.update; tight("Shop Anywhere line #{i + 1}") }
s = open_scene(Scene_ShopSearch); w = s.instance_variable_get(:@stock_window)
w.item_max.times { |i| w.select(i); s.update; tight("Shop search, #{w.item.name}") }
[[0, 0], [2, 0], [3, 5_000], [1, 99_999]].each do |drugs, souls|
  $game_party.lose_item($data_items[62], 99); $game_party.gain_item($data_items[62], drugs); $game_party.gain_item($data_items[88], 1)
  $game_party.lose_gold($game_party.gold); $game_party.gain_gold(souls); $game_variables[38] = 0; SenAnywhere.meet if drugs > 1
  s = open_scene(Scene_SenAnywhere); tight("SEN Anywhere, #{drugs} drugs and #{souls} souls")
end
$game_variables[38] = 100; $game_party.gain_gold(99_999_999)
here = $game_map.map_id
[2, 12, 31, 37, 62, 140, 156].each { |m| $game_map.setup(m); s = open_scene(Scene_SenLens); w = s.instance_variable_get(:@list_window); tight("SEN Lens on map #{m}, #{w.item_max} rows"); next unless s.instance_variable_get(:@zone); s.show(true); tight("  its area, looking"); 40.times { s.update }; tight("  its area") }
$game_map.setup(here)
s = open_scene(Scene_QuestTracker); [0, 3, 4].each { |t| s.instance_variable_get(:@tabs_window).select(t); s.update; w = s.instance_variable_get(:@list_window); w.item_max.times { |i| w.select(i); s.update; tight("Quest Tracker with Route Finder, tab #{t} line #{i + 1}") } }
s = open_scene(Scene_BossTracker); tight("Boss Tracker with Route Finder")
w = s.instance_variable_get(:@list_window)
BossTracker::BOSSES.each { |_, bosses| w.bosses = bosses; bosses.each_index { |k| w.select(k); s.look; tight("Am I ready for #{bosses[k].name}"); s.look_back } }
s = open_scene(Scene_RouteFinder); s.instance_variable_get(:@pages_window).select_symbol(:tale); s.show; w = s.instance_variable_get(:@list_window)
w.item_max.times { |i| w.select(i); s.update; tight("Route Finder, tale #{i + 1}") }
hero = $game_party.leader; $game_variables[14] = hero.id; before = [hero.level, hero.exp]
[1, 99, 700, hero.max_level].each { |lv| hero.change_level(lv, false); s = open_scene(Scene_LevelAnywhere); tight("Level Up Anywhere at #{lv}"); s.change(9999); tight("Level Up Anywhere at #{lv}, as many as possible"); s.level_up; tight("Level Up Anywhere at #{lv}, done") }
hero.change_level(before[0], false); $game_party.gain_gold(99_999_999)
s = open_scene(Scene_Loadouts); w = s.instance_variable_get(:@list_window)
5.times { |i| w.select(i); s.update; tight("Loadouts #{i + 1}") }
$game_party.gain_item(names[0], 1)
s.on_set; tight("Loadouts menu"); s.on_spells; tight("Loadouts spells"); s.on_spells_close; s.on_menu_close
w.select(5); s.update; tight("Loadouts, suggest"); s.on_set; tight("Loadouts, the bosses"); s.on_boss; tight("Loadouts, a suggestion")
s = open_scene(Scene_MessageBacklog); tight("Message Backlog")
s = open_scene(Scene_SoulEditor); tight("Soul Editor")
c = s.instance_variable_get(:@command)
3.times { |i| c.select(i); s.on_command; s.instance_variable_get(:@amount).set_number(99_999_999); tight("Soul Editor amount"); s.on_amount_cancel }
ModSettings.set_opt(ItemGiver, :ALLOW_STORY_ITEMS, true)
s = open_scene(Scene_ItemGiver); tight("Item Giver")
ItemGiver.categories.each { |label, sym|
  w = s.instance_variable_get(:@list_window); w.category = sym
  seen = []
  ItemGiver.list(sym).each_index { |i| next unless i % 10 == 0; w.top_row = i; seen += w.contents.ops.select { |o| o[0] == 'text' && o[11] > o[3] * 1.2 }.map { |o| o[5] } }
  check "Item Giver, #{label}: names fit#{seen.empty? ? '' : ': ' + seen.uniq.first(5).join(' | ')}", seen.empty? }
finish
