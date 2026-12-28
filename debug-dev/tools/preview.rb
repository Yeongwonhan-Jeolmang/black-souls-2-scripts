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

def save(name)
  Snapshot.save(File.join(OUT, name + '.json'))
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
  'message_backlog' => Scene_MessageBacklog, 'loadouts' => Scene_Loadouts }.each do |name, scene|
  open_scene(scene)
  save(name)
end

s = open_scene(Scene_SoulEditor)
s.instance_variable_get(:@command).select(0)
s.on_command
w = s.instance_variable_get(:@amount)
w.openness = 255
w.set_number(1_234_567)
save('soul_editor_amount')
