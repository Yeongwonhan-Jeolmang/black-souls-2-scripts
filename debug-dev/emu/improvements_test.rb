# The nearest chest, Choice Notes without spoilers, and the Mod Menu's
# groups and presets, with real key presses.
require_relative 'harness'
require_relative 'real_keys'
require_relative 'talk'
require_relative 'route_walk'
class Scene_MenuBase; def create_background; end; def dispose_background; end; end
def win(s, n); s.instance_variable_get(n); end
def key(*keys); keys.each { |k| s = SceneManager.scene; next if s.is_a?(Scene_Map); $HELD = []; Input.update; $HELD = [k]; s.update; $HELD = []; 3.times { s.update if SceneManager.scene.equal?(s) } }; end
def show(klass); map_scene; $HELD = []; Input.update; SceneManager.call(klass); s = SceneManager.scene; s.start; s; end
def on_map?; SceneManager.scene.is_a?(Scene_Map); end

def texts(w); w.contents.ops.select { |o| o[0] == 'text' }.map { |o| o[5] }; end
C = ChestFinder; RF = RouteFinder

puts "Chest Finder: the nearest one"
fresh(2); open_everything; srand(8)
def next_to?(t)
  seen = ($walked[[$game_map.map_id, [$game_player.x, $game_player.y]]] ||= flood([$game_player.x, $game_player.y]))
  [[0, 0], [0, 1], [0, -1], [1, 0], [-1, 0]].any? { |a, b| seen[[t[3] + a, t[4] + b]] }
end
# Marks one as taken, the way the game does for that one.
def take(m, e)
  $game_self_switches[[m, e, "A"]] = true
  _, conds = (C::SPECIAL[[m, e]] || []).map { |c, s| [s, c] }.assoc(:done)
  (conds || []).each { |c| c[0] == :sw ? $game_switches[c[1]] = true : c[0] == :item ? $game_party.gain_item($data_items[c[1]], 1) : c[0] == :self ? $game_self_switches[[m, e, c[1]]] = true : nil }
end
# Collects them one after the other, always the nearest, walking there.
def collect(start, most)
  goto(start); got = []; wrong = []
  most.times do
    t = C.nearest or break
    wrong << [t, :twice] if got.include?(t)
    hops = 0
    until RF.here?(t) || hops > 60
      kind, path, = RF.route(t)
      if kind != :open
        f = RF.from_bonfire(t) or (wrong << [t, kind]; break)
        goto(RF::BONFIRES.find { |b| b[0] == f[0] }[1, 3])
        break if RF.here?(t)
        kind, path, = RF.route(t)
        (wrong << [t, kind, :bonfire]; break) unless kind == :open
      end
      (wrong << [t, :exit]; break) unless walkable?(path[0])
      goto(RF.leads_to(path[0])); hops += 1
    end
    wrong << [t, :cant_reach, [$game_map.map_id, $game_player.x, $game_player.y]] unless $game_map.map_id == t[1] && next_to?(t)
    got << t; take(t[1], t[2])
  end
  [got, wrong]
end
RF::BONFIRES.each { |b| $game_switches[b[4]] = true }
got, wrong = collect(STARTS[0], 1200)
left = C.zones.inject(0) { |s, z| s + z.left }
check "from the first bonfire, #{got.size} collected one after the other, each walked to#{wrong.empty? ? '' : ": #{wrong.size} " + wrong.first(5).inspect}", wrong.empty? && got.size > 900
puts "        still left: #{left} #{C::ZONES.map { |n, l| l.map { |m| C.left_on(m).map { |e| [m, e] } } }.flatten(2).inspect}"
fresh(2); open_everything; RF::BONFIRES.each { |b| $game_switches[b[4]] = true }
far = 0
STARTS.sample(8).each do |s|
  goto(s); t = C.nearest; mine = RF.route(t)
  mine = mine[0] == :here ? 0 : mine[1] ? mine[1].size : 99
  other = RF::ZONES.map { |_, l| l }.flatten.select { |m| C.left_on(m).any? }.map { |m| r = RF.route([:items, { m => C.left_on(m) }]); r[0] == :here ? 0 : r[0] == :open ? r[1].size : 99 }.min
  far += 1 if mine > other + 2
end
check "  nothing is clearly nearer than what it picks", far == 0

fresh(2, 24, 57); RF.origin = nil; RF.guide = nil
s = show(Scene_ChestFinder); l = win(s, :@list_window)
check "the first row: #{texts(l)[0]}", l.index == 0 && texts(l)[0].include?("Nearest")
key(:C); t = RF.guide; g = RouteGuide.new; g.update
check "  Enter starts the Route Finder: #{win(g, :@text)}", on_map? && t && t[0] == :item && win(g, :@text).start_with?(RF.target_name(t))
s = show(Scene_RouteFinder); check "  Route Finder has a page for it", win(s, :@list_window).target == t; key(:B)
s = show(Scene_ChestFinder); key(:C); check "  Enter once more stops it", RF.guide.nil? && !on_map?
z = C.zones.index { |x| x.name == "Sewer" }; win(s, :@list_window).select(z + 1); key(:C)
check "  Enter on a zone: the nearest one there", on_map? && RF.guide && C::ZONES.assoc("Sewer")[1].include?(RF.guide[1])
t = RF.guide; $game_map.setup(t[1]); $game_player.moveto(t[3], t[4] + 1); RF.origin = nil; g.update
check "  next to it, still pointing (#{win(g, :@text)})", RF.guide == t && win(g, :@spot) == t[3, 2]
$game_self_switches[[t[1], t[2], "A"]] = true; 11.times { g.update }; check "  taken: #{win(g, :@text)}", RF.guide.nil? && win(g, :@text) == "That's the one"
C::ZONES.assoc("Charles Tavern")[1].each { |m| C.all_on(m).each { |e| $game_self_switches[[m, e, "A"]] = true } }
s = show(Scene_ChestFinder); z = C.zones.index { |x| x.name == "Charles Tavern" }; win(s, :@list_window).select(z + 1); key(:C)
check "  a cleared zone: stays open and says so", !on_map? && RF.guide.nil? && texts(win(s, :@help_window)).join.include?("Nothing left")
key(:A, :A, :B); check "  Shift and Esc as before", on_map?

puts "Choice Notes: no spoilers"
set(NoHScenes, false)
fresh(2); $game_party.gain_gold(100_000)
every = lambda do
  out = {}
  Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].sort.each { |f| m = f[/\d+(?=\.)/].to_i
    load_data(f).events.each { |id, e| e.pages.each_with_index { |q, pg| q.list.each_with_index { |c, n|
      next unless c.code == 102
      it = Game_Interpreter.new; { :@map_id => m, :@event_id => id, :@list => q.list, :@index => n }.each { |a, b| it.instance_variable_set(a, b) }
      ChoiceNotes.notes = {}; ChoiceNotes.read_choices(it, c.parameters); ChoiceNotes.notes.each { |t, x| out[[m, id, pg, n, t]] = x.map(&:first) } } } } }
  out
end
full = every.call; set(ChoiceNotes, true, :NO_SPOILERS); few = every.call; set(ChoiceNotes, false, :NO_SPOILERS)
odd = few.values.flatten.uniq.reject { |t| t =~ /\A(-[\d,]+ souls|[+-]\d+ SEN|Starts a fight|- .+|and \d+ more)\z/ }
check "only costs, SEN and fights in #{few.size} notes (#{full.size} without it)#{odd.first(4).inspect unless odd.empty?}", odd.empty? && few.size > 100 && few.size < full.size
lost = full.reject { |k, x| kept = x.select { |t| t =~ /\A(-[\d,]+ souls|[+-]\d+ SEN|Starts a fight)\z/ }; (kept - (few[k] || [])).empty? }
check "  and none of those left out", lost.empty?

fresh(2)
puts "Mod Menu: groups and presets"
all = ModMenu.entries; listed = ModMenu::GROUPS.map { |_, l| l }.flatten
check "every mod is in one group", listed.sort == all.map(&:label).sort
Scene_ModMenu::LAST[0] = 0; s = show(Scene_ModMenu); l = win(s, :@list); pages = win(s, :@names)
check "opens on All", l.item_max == all.size
key(:R); check "W: Cheats", l.entry.label == "God Mode" && l.item_max == ModMenu::GROUPS[0][1].size
key(:DOWN); l.select(l.entries.index { |e| e.label == "Keep Souls" }); was = KeepSouls.opt(:ENABLED); key(:C); check "  Enter switches a mod there", KeepSouls.opt(:ENABLED) != was; key(:C)
key(:B); s = show(Scene_ModMenu); check "  opened again, on the same page", win(s, :@page) == 1
key(:L, :L); l = win(s, :@list); check "Q, Q: Presets", win(s, :@page) == pages.size - 1 && l.entry.label == "Normal"
state = lambda { ModMenu.now(ModMenu.entries) }; row = lambda { |n| l.select(l.entries.index { |e| e.label == n }) }
before = state.call; full = BorderlessFullscreen.opt(:ENABLED); hs = NoHScenes.opt(:ENABLED); opt = InfiniteFlasks.opt(:REFILL_ONLY)
row["Cheats"]; key(:C); check "Cheats: all of them on", ModMenu::CHEATS.all? { |n| state.call[n] } && GodMode.enabled?
check "  its row says so", l.entry.state == "Now" && l.entry.label == "Cheats"
row["Undo"]; key(:C); check "Undo: as it was", state.call == before
row["Normal"]; key(:C); fr = state.call; check "Normal: no cheats, the rest on", fr.all? { |n, v| v == !ModMenu::CHEATS.include?(n) }
row["My preset 1"]; set(KeepSouls, true); key(:C); mine = state.call; check "My preset 1: Enter saves what's on now", ModSettings.get(:mm_preset_1) == mine && l.entry.label == "My preset 1"
row["Plain game"]; key(:C); check "Plain game: everything off", state.call.values.none?
check "  No H-Scenes, Borderless Fullscreen, the hotkeys and options aren't touched", BorderlessFullscreen.opt(:ENABLED) == full && NoHScenes.opt(:ENABLED) == hs && ModMenu.hotkeys? && InfiniteFlasks.opt(:REFILL_ONLY) == opt
row["My preset 1"]; key(:C); check "My preset 1 again: back to what was saved", state.call == mine
ModSettings.instance_variable_set(:@data, nil); check "  also after a restart", ModSettings.get(:mm_preset_1) == mine
key(:RIGHT); o = win(s, :@options); o.openness = 255; set(KeepSouls, false); key(:C); check "  its options: save over it", ModSettings.get(:mm_preset_1)["Keep Souls"] == false && l.active
row["My preset 1"]; key(:RIGHT); o.openness = 255; key(:DOWN, :C); check "  and empty it", ModSettings.get(:mm_preset_1).nil? && l.entry.state == "Empty"
row["Normal"]; key(:C, :B); check "Esc closes it", on_map?; Scene_ModMenu::LAST[0] = 0
finish
