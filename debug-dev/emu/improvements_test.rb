# The Mod Menu's groups and presets, with real key presses.
require_relative 'harness'
require_relative 'real_keys'
require_relative 'talk'
class Scene_MenuBase; def create_background; end; def dispose_background; end; end
def win(s, n); s.instance_variable_get(n); end
def key(*keys); keys.each { |k| s = SceneManager.scene; next if s.is_a?(Scene_Map); $HELD = []; Input.update; $HELD = [k]; s.update; $HELD = []; 3.times { s.update if SceneManager.scene.equal?(s) } }; end
def show(klass); map_scene; $HELD = []; Input.update; SceneManager.call(klass); s = SceneManager.scene; s.start; s; end
def on_map?; SceneManager.scene.is_a?(Scene_Map); end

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
before = state.call; full = BorderlessFullscreen.opt(:ENABLED); opt = InfiniteFlasks.opt(:REFILL_ONLY)
row["Cheats"]; key(:C); check "Cheats: all of them on", ModMenu::CHEATS.all? { |n| state.call[n] } && GodMode.enabled?
check "  its row says so", l.entry.state == "Now" && l.entry.label == "Cheats"
row["Undo"]; key(:C); check "Undo: as it was", state.call == before
row["Normal"]; key(:C); fr = state.call; check "Normal: no cheats, the rest on", fr.all? { |n, v| v == !ModMenu::CHEATS.include?(n) }
row["My preset 1"]; set(KeepSouls, true); key(:C); mine = state.call; check "My preset 1: Enter saves what's on now", ModSettings.get(:mm_preset_1) == mine && l.entry.label == "My preset 1"
row["Plain game"]; key(:C); check "Plain game: everything off", state.call.values.none?
check "  Borderless Fullscreen, the hotkeys and options aren't touched", BorderlessFullscreen.opt(:ENABLED) == full && ModMenu.hotkeys? && InfiniteFlasks.opt(:REFILL_ONLY) == opt
row["My preset 1"]; key(:C); check "My preset 1 again: back to what was saved", state.call == mine
ModSettings.instance_variable_set(:@data, nil); check "  also after a restart", ModSettings.get(:mm_preset_1) == mine
key(:RIGHT); o = win(s, :@options); o.openness = 255; set(KeepSouls, false); key(:C); check "  its options: save over it", ModSettings.get(:mm_preset_1)["Keep Souls"] == false && l.active
row["My preset 1"]; key(:RIGHT); o.openness = 255; key(:DOWN, :C); check "  and empty it", ModSettings.get(:mm_preset_1).nil? && l.entry.state == "Empty"
row["Normal"]; key(:C, :B); check "Esc closes it", on_map?; Scene_ModMenu::LAST[0] = 0
finish
