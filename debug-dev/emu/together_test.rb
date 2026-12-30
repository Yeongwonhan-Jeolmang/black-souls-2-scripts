# What the mods do with each other: hotkeys picked in the Mod Menu, Enter in
# the trackers, SEN Lens for the whole area, the backlog built in parts, and
# Route Finder's search for many targets at once.
require_relative 'harness'
require_relative 'real_keys'
require_relative 'talk'
class Scene_MenuBase; def create_background; end; def dispose_background; end; end
def win(s, n); s.instance_variable_get(n); end
def show(klass); map_scene; $HELD = []; $KEYS_DOWN = []; Input.update; SceneManager.call(klass); s = SceneManager.scene; s.start; s; end
def key(*keys); keys.each { |k| s = SceneManager.scene; next if s.is_a?(Scene_Map); $HELD = []; Input.update; $HELD = [k]; s.update; $HELD = []; 2.times { s.update if SceneManager.scene.equal?(s) } }; end
fresh(2, 24, 57); RouteFinder.origin = [2, 24, 57]

puts "Hotkeys"
M = ModMenu
pick = lambda do |label, vk|
  s = show(Scene_ModMenu); l = win(s, :@list); s.turn(1) until win(s, :@page) == 0
  l.select(l.entries.index { |e| e.label == label }); s.on_options; o = win(s, :@options)
  o.select(win(o, :@options).index { |x| x.label == "Hotkey" })
  s.on_option; $KEYS_DOWN = [0x0D]; s.update; $KEYS_DOWN = []; s.update; $KEYS_DOWN = [vk]; s.update
  text = win(win(s, :@help_window), :@text); 3.times { Input.update; s.update }; $KEYS_DOWN = []; Input.update; s.update
  @menu = s; [text, l.entry.key, M.picking, o.active]
end
r = pick["Shop Anywhere", 0x4A]; check "Shop Anywhere on J: #{r.inspect}", r == ["Shop Anywhere: J", "J", nil, true]
opens = lambda { |look, *vk| map_scene; [ShopAnywhere, QuestTracker].each(&:clear_request); press_vk(*vk); opened_by(look) }
check "  J opens it, B doesn't anymore", opens[:shopanywhere_check_open, 0x4A] == Scene_ShopAnywhere && opens[:shopanywhere_check_open, 0x42] == Scene_Map
r = pick["Shop Anywhere", 0x45]; check "E: #{r[0]}", r[0] == "E is already SEN Anywhere's key." && r[1] == "J"
r = pick["Shop Anywhere", 0x5A]; check "Z: #{r[0]}", r[0] == "The game uses that key itself." && r[1] == "J"
r = pick["Shop Anywhere", 0x1B]; check "Esc: stays", r[1] == "J" && r[2].nil?
r = pick["Quest Tracker", 0x4A]; check "with Shift it's another key: #{r[0]}", r[1] == "Shift+J" && opens[:questtracker_check_open, 0x10, 0x4A] == Scene_QuestTracker && opens[:shopanywhere_check_open, 0x4A] == Scene_ShopAnywhere
on = GodMode.enabled?; r = pick["God Mode", 0x48]; check "God Mode on H, and picking it doesn't switch it: #{r[0]}", r[1] == "H" && GodMode.enabled? == on
press_vk(0x48); check "  H switches it", GodMode.enabled? != on; press_vk(0x48); press_vk(0x10, 0x48); check "  back, and not with Shift", GodMode.enabled? == on
Input.push(:F7) if Input.respond_to?(:push); Input.update; check "  F7 doesn't anymore", GodMode.enabled? == on
others = M::HOTKEYS.keys - ["Shop Anywhere", "Quest Tracker", "God Mode"]; free = M::FREE_KEYS - [0x4A, 0x48]
bad = others.reject { |l| k = free.find { |f| !M::HOTKEYS.any? { |_, (n, c, _)| M.key_code(n, c) == f } }; pick[l, k][1].to_s.end_with?(M.key_name(k)) && M.key_code(*M::HOTKEYS[l][0, 2]) == k }
check "every other mod's too #{bad.inspect unless bad.empty?}", bad.empty?
kept = ModSettings.get(:mm_keys); M.reset_keys; ModSettings.set(:mm_keys, kept); M.load_keys; check "kept for the next start", M.hotkey_text("God Mode") == "H" && M.hotkey_text("Shop Anywhere") == "J"
M.reset_keys; M.load_keys
r = pick["God Mode", 0x08]; check "Backspace gives the first one: #{r[0]}", r[1] == "F7"
s = show(Scene_ModMenu); l = win(s, :@list); pick["Shop Anywhere", 0x4A]; s = @menu; l = win(s, :@list); s.on_options_close; l.select(l.entries.index { |e| e.label == "Hotkeys" }); s.on_options; s.on_option
check "'All hotkeys as they came'", M::HOTKEYS.keys.map { |n| M.hotkey_text(n) } == %w[F7 F8 F4 L F3 Shift+F11 F11 Shift+F3 Shift+F8 Shift+F7 F6 N R I G E B U T] && l.entries.find { |e| e.label == "Shop Anywhere" }.key == "B"

puts "Trackers"
s = show(Scene_BossTracker); key(:C); check "Enter on the first boss: am I ready?", win(s, :@plan_window) && RouteFinder.guide.nil?; key(:C); check "  Enter again: #{RouteFinder.guide.inspect}", RouteFinder.guide && SceneManager.scene.is_a?(Scene_Map)
t = BossTracker::BOSSES.values.flatten.map { |b| [b.name, BossTracker.route_target(b)] }; no = t.select { |_, x| x.nil? }.map(&:first)
check "#{t.size - no.size} of #{t.size} can be led to, not: #{no.join(', ')}", no.size < 14 && t.all? { |_, x| x.nil? || RouteFinder.known?(x) }
RouteFinder.guide = nil; s = show(Scene_QuestTracker); win(s, :@tabs_window).select(3); s.update; l = win(s, :@list_window); l.select(3); help = win(win(s, :@help_window), :@text); key(:C)
check "Enter on a tale: #{RouteFinder.guide && RouteFinder.target_name(RouteFinder.guide)}", RouteFinder.guide == [:tale, 3] && help.end_with?("Enter: lead me there") && help.count("\n") == 2
RouteFinder.guide = nil; ss(181, 13, "A"); s = show(Scene_QuestTracker); win(s, :@tabs_window).select(3); s.update; key(:C); check "  a returned one: nothing", RouteFinder.guide.nil? && SceneManager.scene.equal?(s)
s = show(Scene_QuestTracker); win(s, :@tabs_window).select(4); s.update; win(s, :@list_window).select(2); key(:C); check "Enter on a talk: #{RouteFinder.guide.inspect}", RouteFinder.guide == [:zone, "Beach of Grief"]
s = show(Scene_QuestTracker); win(s, :@tabs_window).select(2); s.update; key(:C); check "  not on covenants", SceneManager.scene.equal?(s)

puts "SEN Lens, whole area"
bad = RouteFinder::ZONES.map { |n, l| l }.flatten.reject { |m| m.between?(203, 306) }.reject do |m|
  fresh(m); var(38, 100); $game_map.refresh; a = SenLens.rows; b = SenLens.group(SenLens.rows_of(m)); a.map(&:to_a) == b.map(&:to_a)
end
check "a map you aren't on gives the same as standing on it #{bad.inspect unless bad.empty?}", bad.empty?
fresh(12); s = show(Scene_SenLens); a = win(s, :@list_window).item_max; key(:RIGHT); 30.times { s.update }; b = win(s, :@list_window).item_max
check "Right: #{a} rows here, #{b} in the area: #{win(win(s, :@help_window), :@text)}", b > a && win(s, :@todo).empty?
key(:LEFT); check "  Left: back to #{win(s, :@list_window).item_max}", win(s, :@list_window).item_max == a

puts "Message Backlog"
srand 4; MessageBacklog.log.clear
300.times { |i| rand(4) == 0 && i > 0 ? MessageBacklog.add(:choice, nil, ["Answer #{i}"], "", 0) : MessageBacklog.add(:say, "Alice", ["Line #{i} " + "word " * rand(40)] * (1 + rand(3)), rand(2) == 0 ? "ノーデ" : "", 0) }
MessageBacklog.wrap_cache = {}; w = Window_MessageBacklog.new; first = win(w, :@rows).size; shown = lambda { win(w, :@rows)[win(w, :@top), w.page_rows] }; before = shown.call
n = 0; n += 1 while !w.built? && w.update.nil? | true && n < 200
whole = w.rows_for(MessageBacklog.log); whole.pop if whole.last[0] == :sep
check "#{first} rows at once, all #{win(w, :@rows).size} after #{n} frames, the same as in one go", win(w, :@rows).map { |x| x[0, 3] } == whole.map { |x| x[0, 3] } && first < whole.size / 4
check "  and what you're looking at doesn't move", shown.call == before

puts "Route Finder, many at once"
bad = []
[[2, 24, 57], [12, 10, 10], [31, 20, 20], [65, 8, 90]].each do |o|
  srand o[0]; fresh(*o); RouteFinder.origin = RouteFinder::REACH.key?(o) ? o : nil; 200.times { sw(200 + rand(500)) }; RouteFinder::BONFIRES.each { |b| sw(b[4]) if b[4] && rand < 0.5 }
  goals = (0...31).map { |i| RouteFinder.goal([:tale, i]) }.uniq.reject { |g| RouteFinder.here?(g) }; from = RouteFinder.from_here
  [true, false].each { |strict| all = RouteFinder.search_all(from, goals, strict); goals.each { |g| one = RouteFinder.search(from, g, strict); bad << [o, g, strict] unless one == all[g] } }
end
check "the same routes as one by one #{bad.first(3).inspect unless bad.empty?}", bad.empty?
finish
