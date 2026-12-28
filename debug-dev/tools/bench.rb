# How much time do the mods take? Runs what they do every frame on all maps,
# opens every screen, and redraws the HP bars of every fight.
#
#   ruby tools/bench.rb
#
# At 60 frames a second the game has 16.7 ms per frame. This runs on your
# newer Ruby without drawing anything for real, so expect the game to be a
# few times slower. "Objects" is how much is thrown away again: a lot of it
# every frame makes the game stutter.
require_relative '../config'
ARGV.replace([])
require_relative '../emu/harness'

DRAWS = Hash.new(0)
class Bitmap
  %w[fill_rect gradient_fill_rect blt stretch_blt draw_text text_size].each do |name|
    before = instance_method(name)
    define_method(name) { |*args| DRAWS[name] += 1; before.bind(self).call(*args) }
  end
end

class Timer
  def initialize; @n, @sum, @max, @objects, @draws = 0, 0.0, 0.0, 0, 0; end

  def run
    objects, draws = GC.stat(:total_allocated_objects), DRAWS.values.inject(0, :+)
    start  = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    result = yield
    time   = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
    @n   += 1
    @sum += time
    @max  = time if time > @max
    @objects += GC.stat(:total_allocated_objects) - objects
    @draws   += DRAWS.values.inject(0, :+) - draws
    result
  end

  def show(name)
    puts "%-42s %8.3f ms  slowest %7.2f ms  %7d objects  %6.1f drawing calls" % [name, @sum / @n * 1000, @max * 1000, @objects / @n, @draws.to_f / @n] if @n > 0
  end
end

$keys = []
class << Input
  def trigger?(k); $keys.include?(k); end
  def repeat?(k);  $keys.include?(k); end
  def press?(k);   false;             end
end
srand 1
KURE::ShortMove::MOVE_LIST.each { |m| $game_switches[m[0][1]] = true }

puts "", "Every frame on the map"
times = Hash.new { |h, k| h[k] = Timer.new }
map_scene
[1, 2, 5, 33, 66, 161].each do |map|
  $game_map.setup(map)
  $game_map.interpreter.clear
  $game_player.moveto($game_map.width / 2, $game_map.height / 2)
  90.times do
    StealthMode.instance_variable_set(:@enabled, false)
    times["(the game's own map and events)"].run { $game_map.update(false) }
    StealthMode.instance_variable_set(:@enabled, true)
    times["the same with Stealth Mode"].run { $game_map.update(false) }
    times["Hotkeys of all mods"].run { Input.update }
  end
end
times.each { |name, t| t.show(name) }

puts "", "Screens"
$game_map.setup(2)
$game_player.moveto(24, 57)
300.times { |i| MessageBacklog.add(:say, "Alice", ["Line #{i} of something that somebody said."] * 3, "", 0) }
[Scene_ModMenu, Scene_ItemGiver, Scene_SoulEditor, Scene_BonfireTeleport, Scene_Loadouts, Scene_MessageBacklog].each do |scene|
  map_scene
  SceneManager.call(scene)
  s = SceneManager.scene
  s.prepare(BonfireTeleport.destinations) if scene == Scene_BonfireTeleport
  open, idle, move = Timer.new, Timer.new, Timer.new
  open.run { s.start }
  60.times { idle.run { s.update } }
  60.times do |i|
    $keys = [scene == Scene_MessageBacklog ? :UP : :DOWN]
    move.run { s.update }
  end
  $keys = []
  name = scene.name.sub('Scene_', '')
  open.show("#{name}: opening")
  idle.show("#{name}: first 60 frames")
  move.show("#{name}: moving the cursor")
end

puts "", "Battles"
bars = Timer.new
spot = Struct.new(:x, :y, :height, :battler)
$data_troops.compact.each do |t|
  next if t.members.empty?
  $game_troop.setup(t.id)
  sprite = Sprite_EnemyStatus.new(nil, $game_troop.members.map { |e| spot.new(e.screen_x, e.screen_y, 100, e) })
  bars.run { sprite.draw_status }
end
bars.show("Enemy HP Display: drawing all bars")
