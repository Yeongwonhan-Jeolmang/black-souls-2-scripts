# Bonfire Teleport: every bonfire, compared with the game's own warp.
require_relative '../config'
ARGV.replace([Cfg.mod('BonfireTeleport')]) if ARGV.empty?
require_relative 'harness'
MOVE = KURE::ShortMove::MOVE_LIST
check "nothing lit: nothing listed", BonfireTeleport.destinations.empty?
# What the game's own list shows, asked from its window.
def game_list
  w = Window_k_ShortMove_Command.allocate
  w.instance_variable_set(:@list, [])
  w.make_command_list
  w.instance_variable_get(:@list).select { |c| c[:enabled] }.map { |c| [c[:name], c[:ext][1]] }
end
same = lambda { BonfireTeleport.destinations.map { |d| [d.name, d.number] } == game_list }
MOVE.each { |m| $game_switches[m[0][1]] = true }
all = BonfireTeleport.destinations
check "all #{MOVE.size} bonfires found, the same ones the game lists", all.size == MOVE.size && same.call
$game_switches[MOVE[3][0][1]] = false
check "an unlit bonfire isn't listed", BonfireTeleport.destinations.size == MOVE.size - 1 && same.call
srand 4
check "the same as the game's list with any 50 sets of bonfires lit", 50.times.all? { MOVE.each { |m| $game_switches[m[0][1]] = rand(2) == 0 }; same.call }
MOVE.each { |m| $game_switches[m[0][1]] = true }

all.each do |d|
  $game_map.setup(2); $game_player.moveto(24, 57)
  $game_switches[22] = $game_switches[72] = $game_switches[428] = $game_switches[99] = $game_switches[45] = true
  $game_party.members[0].hp -= 1 if $game_party.members[0].hp > 1
  hp = $game_party.members[0].hp
  BonfireTeleport.travel(d)
  done = run_event
  p = $game_player
  want = MOVE[d.number][1]
  ok = done && [$game_map.map_id, p.x, p.y, p.direction] == want &&
       [31, 29, 30].map { |v| $game_variables[v] } == want[0, 3] &&       # new respawn point
       $game_switches[22] && ![72, 428, 99, 45, 7].any? { |s| $game_switches[s] } &&
       hp == $game_party.members[0].hp && $game_map.screen.brightness == 255
  near = $game_map.events.values.any? { |e| (e.x - p.x).abs + (e.y - p.y).abs <= 2 && e.instance_variable_get(:@event).pages.any? { |pg| pg.list.any? { |c| c.code == 117 && c.parameters[0] == 1 } } }
  check "#{d.name}: arrives#{near ? ' beside the bonfire' : ''}, respawn set, invaders gone", ok
end

$game_map.setup(2)
check "open in Lutwidge Town", !BonfireTeleport.blocked?
{ 98 => 'prologue', 189 => 'ending', 391 => 'ending', 178 => 'nightmare', 175 => 'the dream', 203 => 'Chaos Dungeon', 406 => 'Chaos Dungeon, floor 80', 271 => 'its last boss',
  408 => 'Ashes Reignited', 374 => 'last boss', 383 => 'Liddell house', 100 => 'Room of Reminiscence' }.each do |id, what|
  $game_map.setup(id)
  check "closed in map #{id} (#{what})", BonfireTeleport.blocked?
end
$game_map.setup(2)
BonfireTeleport::BLOCK_SWITCHES.each { |s| $game_switches[s] = true; check("closed while switch #{s} is on", BonfireTeleport.blocked?); $game_switches[s] = false }
$game_system.menu_disabled = true;  check "closed while the menu is disabled", BonfireTeleport.blocked?
$game_system.menu_disabled = false
# Every map, by how you die in it. 11 and 68 bring you back to a bonfire with
# Warp; the others (186, 269, 296, 298) keep you in a closed route.
calls = lambda { |id| load_data(sprintf('Data/Map%03d.rvdata2', id)).events.values.map { |e| e.pages.map { |pg| pg.list.select { |c| c.code == 117 }.map { |c| c.parameters[0] } } }.flatten.uniq }
ids   = Dir[Cfg::DATA_COPY + '/Map[0-9]*.rvdata2'].map { |f| f[/(\d+)\.rvdata2/, 1].to_i }.sort - [29]
shut  = ids.select { |id| BonfireTeleport.blocked_map?(id) && calls[id].include?(1) }
check "every area with a warp bonfire allows it#{shut.inspect unless shut.empty?}", shut.empty?
open_ = ids.select { |id| !BonfireTeleport.blocked_map?(id) && ([185, 186, 269, 296, 298] & calls[id]).any? }
check "every closed route is closed#{open_.inspect unless open_.empty?}", open_.empty?
shut  = ids.select { |id| BonfireTeleport.blocked_map?(id) && calls[id].include?(11) }
check "nowhere closed that a death takes you out of#{shut.inspect unless shut.empty?}", shut.empty?
finish
