# Exit Labels: every exit in the game, checked by walking into it with the
# game's own event.
require_relative '../config'
ARGV.replace([Cfg.mod('ExitLabels')]) if ARGV.empty?
require_relative 'harness'
L = ExitLabels
srand 3
n = 0; silent = []; wrong = []
names = Hash[Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].map { |f| [f[/\d+(?=\.)/].to_i, load_data(f).display_name] }]
UNNAMED = { 44 => "Nameless Forest", 161 => "Nameless Forest", 162 => "Nameless Forest", 50 => "Mental Ward", 176 => "Mental Ward" }
check "the names are the game's own", L::NAMES.all? { |m, t| names[m] == t || (names[m].empty? && UNNAMED[m] == t) }
go = lambda do |list, id|
  $game_message.clear
  $game_player.instance_variable_set(:@transferring, false)
  # Some move you along their own map first.
  play_event(list, id) do
    away = $game_player.instance_variable_get(:@new_map_id) != $game_map.map_id
    $game_player.instance_variable_set(:@transferring, false) if $game_player.transfer? && !away
    $game_player.transfer?
  end
  to = $game_player.transfer? ? $game_player.instance_variable_get(:@new_map_id) : nil
  $game_player.instance_variable_set(:@transferring, false)
  to
end
(names.keys - [29]).sort.each do |m|
  3.times do |round|
    (1..1100).each { |i| $game_switches[i] = round > 0 && rand < 0.4 }
    $game_map.setup(m)
    $game_map.events.each do |id, ev|
      next unless ev.trigger == 1 && ev.list && ev.list.any? { |c| c.code == 201 }
      to = L.destination(ev.list)
      (silent << [m, id]; next) if to.nil?
      # Some only let you through while a condition holds. The label names the
      # only place it can lead to, so nothing at all is fine too.
      n += 1
      real = go.call(ev.list, id)
      wrong << [m, id, to, real] unless real == to || real.nil?
    end
  end
end
check "#{n} exits lead where the label says#{wrong.empty? ? '' : ": #{wrong.uniq.first(5).inspect}"}", wrong.empty? && n > 2000
puts "        without a label (questions, fights, same map): #{silent.uniq.size} events"
(1..1100).each { |i| $game_switches[i] = false }
check "a place without a name gets no label", L.text(276, 277).nil?
check "same zone or not", L.text(38, 71) == "Another part of Spore Forest" && L.text(38, 5) == "To Lutwidge Town"

# Map 5 has no events at its edges: regions of the floor call common events.
$game_map.setup(5); $game_map.interpreter.clear
gs = L.exits
check "floor that leads away has labels: #{gs.map(&:first).uniq.join(', ')}", ["To Sewer", "To Dodgson Bridge", "To Brothel Street", "Another part of Lutwidge Town"].all? { |t| gs.any? { |g| g[0] == t } }
right = gs.select { |g| L.region_exits.any? { |t, x, y| t == g[0] && g[1].include?([x, y]) } }.all? do |t, tiles|
  x, y = tiles[0]; r = $game_map.region_id(x, y)
  list = $data_common_events[$game_map.instance_variable_get(:@event_call_regions)[r][0]].list
  L.text(5, go.call(list, 0)) == t
end
check "  and lead there with the game's own common events", right
$game_map.setup(34); check "a hole you fall to your death in has none", L.region_exits.empty?

$game_map.setup(4); $game_map.interpreter.clear
gs = L.exits
check "side-by-side tiles share one label", gs.size < $game_map.events.values.count { |e| e.trigger == 1 } && gs.all? { |g| g[1].size > 0 }
g = gs[0]; x, y = g[1][0]
$game_player.moveto(x, y); map_scene
s = ExitLabelSprites.new; 20.times { s.update }
sp = s.instance_variable_get(:@sprites)
check "shows up close (#{g[0]})", sp[g] && sp[g].opacity == 255
check "stays inside the screen", sp.values.all? { |q| q.x >= 0 && q.y >= 0 && q.x + q.bitmap.width <= 640 && q.y + 26 <= 480 }
$game_message.add("x"); s.update
check "hides while someone talks", sp.empty?
$game_message.clear; s.update; far = ExitLabels::RANGE
$game_player.moveto(*(0...$game_map.width).to_a.product((0...$game_map.height).to_a).find { |a, b| gs.all? { |q| q[1].all? { |c, d| (a - c).abs > far || (b - d).abs > far } } })
20.times { s.update }
check "fades out when you walk away", sp.empty?
over = 0
(names.keys - [29]).each do |m|
  $game_map.setup(m)
  L.exits.each do |t, tiles|
    $game_player.moveto(*tiles[0]); s = ExitLabelSprites.new; 2.times { s.update }
    b = s.instance_variable_get(:@sprites).values.map { |q| [q.x, q.y, q.bitmap.width] }
    b.combination(2) { |p, q| over += 1 if (p[1] - q[1]).abs < 26 && p[0] < q[0] + q[2] && q[0] < p[0] + p[2] }
    over += 1 if b.any? { |a, c, w| a < 0 || c < 0 || a + w > 640 || c + 26 > 480 }
  end
end
check "labels never overlap or leave the screen, at any exit", over == 0
finish
