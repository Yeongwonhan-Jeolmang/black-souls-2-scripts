# Opens the mods' screens and saves what they draw, for preview.py to turn
# into pictures. Good for checking a layout without starting the game.
#
#   ruby tools/preview.rb && python tools/preview.py    -> work\preview\*.png
#   (PowerShell: run the two commands one after the other)
require_relative '../config'
ARGV.replace([])
require_relative '../emu/harness'
require_relative '../emu/snapshot'
require 'fileutils'
OUT = File.join(Cfg::ROOT, 'work', 'preview')
FileUtils.mkdir_p(OUT)

$keys = []
class << Input
  def trigger?(k); $keys.include?(k); end
  def repeat?(k);  $keys.include?(k); end
  def press?(k);   false;             end
end

# area = a map picture behind it all: [map, x, y, width, height on the screen, left, top, tiles wide, tiles high]
def save(name, area = nil, without = [])
  Snapshot.save(File.join(OUT, name + '.json'), area, without)
  puts name
end

def open_scene(scene)
  $WINDOWS.clear
  $SPRITES.clear
  map_scene
  SceneManager.call(scene)
  s = SceneManager.scene
  s.prepare(BonfireTeleport.destinations) if scene == Scene_BonfireTeleport
  s.start
  s
end

def press(scene, *keys)
  $keys = keys
  scene.update
  $keys = []
end

# A save somewhere in the middle of the game.
srand 3
KURE::ShortMove::MOVE_LIST.first(14).each { |m| $game_switches[m[0][1]] = true }
$game_map.setup(2)
$game_player.moveto(24, 57)
RouteFinder.origin = [2, 24, 57]
(200..620).each { |i| $game_switches[i] = rand < 0.2 }   # some progress
$game_variables[11] = 4
$game_variables[38] = 60
ShopAnywhere::SELLERS.each { |x| ShopAnywhere.log[x.name] = true }
$game_switches[51] = $game_switches[176] = $game_self_switches[[101, 9, "A"]] = true
SenAnywhere.meet
[68, 69, 70, 71].each_with_index { |v, i| $game_variables[v] = i }
ChestFinder::EVENTS.each { |m, (a, b)| (a + b).each { |e| $game_self_switches[[m, e, "A"]] = true if m < 70 && rand < 0.6 } }
me = $game_party.members[0]
me.name = "Grimm"
me.change_level(40, false)
$game_party.gain_gold(48_250)
[[1, 5], [2, 3], [3, 12], [18, 4], [30, 6], [26, 14]].each { |id, n| $game_party.gain_item($data_items[id], n) }
$data_skills.compact.select { |k| k.stype_id == 1 && !k.name.empty? && !k.icon_index.zero? }.first(14).each { |k| me.learn_skill(k.id) }
rings = $data_armors.compact.select { |x| x.etype_id == 4 && !x.name.empty? }
rings.values_at(1, 5, 9, 21).each_with_index { |r, i| $game_party.gain_item(r, 1); me.change_equip(4 + i, r) }
Loadouts.save(0)
$game_party.gain_item($data_weapons[112], 1)
me.change_equip(0, $data_weapons[112])
Loadouts.save(1)
[["Lizard Bill", "Welcome, welcome. Have a look at my wares."], [nil, "The door is locked from the other side."],
 ["Red Hood", "Don't fall behind."]].each { |name, text| MessageBacklog.add(:say, name, [text], "", 0) }
MessageBacklog.add(:choice, nil, ["I'll be careful."], "", 0)

{ 'mod_menu' => Scene_ModMenu, 'item_giver' => Scene_ItemGiver, 'soul_editor' => Scene_SoulEditor, 'bonfire_teleport' => Scene_BonfireTeleport,
  'quest_tracker' => Scene_QuestTracker, 'boss_tracker' => Scene_BossTracker, 'ending_tracker' => Scene_EndingTracker,
  'shop_anywhere' => Scene_ShopAnywhere, 'shop_search' => Scene_ShopSearch, 'sen_anywhere' => Scene_SenAnywhere,
  'chest_finder' => Scene_ChestFinder, 'route_finder' => Scene_RouteFinder, 'message_backlog' => Scene_MessageBacklog, 'loadouts' => Scene_Loadouts }.each do |name, scene|
  open_scene(scene)
  save(name)
end
$game_variables[14] = me.id; s = open_scene(Scene_LevelAnywhere); s.change(2); save('level_anywhere')

s = open_scene(Scene_SoulEditor)
s.instance_variable_get(:@command).select(0)
s.on_command
w = s.instance_variable_get(:@amount)
w.openness = 255
w.set_number(1_234_567)
save('soul_editor_amount')

s = open_scene(Scene_WorldMap)
s.update until s.instance_variable_get(:@sprites).size == WorldMap.shown.size
save('world_map')
if Dir[File.join(GFX, 'Tilesets', '*')].any?
  press(s, :C)
  s.update until s.instance_variable_get(:@painter).done?
  s.update
  close, a = s.instance_variable_get(:@close), s.area
  save('world_map_close', [2, close.x, close.y, close.bitmap.width * close.zoom_x, close.bitmap.height * close.zoom_y, a.left, a.top, a.width, a.height], [close])
end

$WINDOWS.clear
$SPRITES.clear
map_scene
$game_map.interpreter.clear
RouteFinder.guide = [:zone, "Sewer"]
[RouteGuide, ExitLabelSprites, ChestMarks].each { |k| o = k.new; 20.times { o.update } }
m = $game_map
save('on_the_map', [2, -m.display_x * 32, -m.display_y * 32, m.width * 32, m.height * 32, 0, 0, m.width, m.height])

s = open_scene(Scene_RouteFinder); s.instance_variable_get(:@pages_window).select_symbol(:tale); s.show; save('route_finder_tales')
$game_map.setup(37); open_scene(Scene_SenLens); save('sen_lens')
$WINDOWS.clear
$SPRITES.clear
$game_switches[675] = $game_switches[673] = $game_switches[674] = true; $game_switches[664] = false; $game_variables[119] = 12; $game_variables[117] = 0; $game_variables[60] = 0
$game_map.setup(207); $game_player.moveto(12, 20); o = DungeonBox.new; o.update; m = $game_map
save("chaos_dungeon", [207, -m.display_x * 32, -m.display_y * 32, m.width * 32, m.height * 32, 0, 0, m.width, m.height])
$game_switches[675] = false
$WINDOWS.clear
$SPRITES.clear
$game_map.setup(380); [947, 948, 956].each { |i| $game_switches[i] = true }; [957, 981, 982].each { |i| $game_switches[i] = false }; $game_variables[892] = 1; $game_variables[893] = 4
o = MansionClockBox.new; o.update; save('mansion_clock')
$WINDOWS.clear
$SPRITES.clear
$game_map.setup(1)
$game_player.moveto(20, 41)
o = TrapMarks.new; 20.times { o.update }
m = $game_map
save('traps', [1, -m.display_x * 32, -m.display_y * 32, m.width * 32, m.height * 32, 0, 0, m.width, m.height])
