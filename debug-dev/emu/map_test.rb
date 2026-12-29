# World Map: its data against the game's maps, and the screen itself.
require_relative '../config'
ARGV.replace([Cfg.mod('WorldMap')]) if ARGV.empty?
require_relative 'harness'
W = WorldMap
maps = {}; Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].each { |f| maps[f[/\d+(?=\.)/].to_i] = load_data(f) }
A = W.areas
check "#{A.size} areas, all inside their maps", A.all? { |id, a| m = maps[id]; a.left + a.width <= m.width && a.top + a.height <= m.height }
own = {}; A.each { |id, a| own[id] = 1 if maps[id].display_name.empty? }   # the game gives those no name
check "names are the game's own", A.all? { |id, a| own[id] || a.name.sub(/ \d+\z/, "") == maps[id].display_name }
bad = A.to_a.combination(2).select { |(_, a), (_, b)| a.x < b.x + b.w - 0.6 && b.x < a.x + a.w - 0.6 && a.y < b.y + b.h - 0.6 && b.y < a.y + a.h - 0.6 }
check "no two areas overlap", bad.empty?
wrong = 0
W::EXITS.each { |id, l| l.each { |x, y, to, tx, ty| a, b = A[id], A[to]
  wrong += 1 unless x.between?(a.left, a.left + a.width) && y.between?(a.top, a.top + a.height) && b } }
check "exits are on their areas", wrong == 0
items = W::ITEMS.map { |id, l| l.map { |x, y, e, k| ev = maps[id].events[e]; [ev.x, ev.y] == [x, y] && ev.pages.any? { |p| !p.list.empty? } } }.flatten
check "#{items.size} chests and pickups are where the game has them", items.all? && items.size > 700
warps = KURE::ShortMove::MOVE_LIST.map { |(_, on, _, _), _| on }
fires = W::BONFIRES.map { |id, l| l.map { |x, y, s| s.nil? || warps.include?(s) || maps[id].events.values.any? { |e| e.x == x && e.y == y && e.pages.any? { |p| p.list.any? { |c| c.code == 121 && c.parameters[0] == s } } } } }.flatten
check "#{fires.size} bonfires, each with its own switch", fires.all? && W::BONFIRES.values.flatten(1).count { |f| f[2].nil? } == 1 && fires.size >= 36
pix = A.map { |_, a|
  grid = Array.new(a.width * a.height)
  W.small_picture(a).ops.each { |_, x, y, w, h, c| h.times { |k| grid.fill(c, (y + k) * a.width + x, w) } }
  colors = a.colors.scan(/../).map(&:hex).each_slice(3).map { |r, g, l| Color.new(r, g, l).to_a }
  dots = Zlib::Inflate.inflate(a.dots.unpack("m")[0]).unpack("C*").map { |v| [v >> 4, v & 15] }.flatten
  grid == dots.first(grid.size).map { |v| colors[v] }
}
check "every small picture is right, dot by dot", pix.all?

press = lambda { |*keys| $PRESSED = keys }
class << Input
  def trigger?(k); ($PRESSED || []).include?(k); end
  def repeat?(k);  ($PRESSED || []).include?(k); end
  def press?(k);   ($PRESSED || []).include?(k); end
end
$game_map.setup(2); $game_player.moveto(24, 57)
open = lambda { map_scene; SceneManager.call(Scene_WorldMap); s = SceneManager.scene; s.start; s }
s = open.call
inside = W::EXITS.all? { |id, l| l.all? { |x, y, to, tx, ty| [[id, x, y], [to, tx, ty]].all? { |m, px, py|
  a = A[m]; p, q, r = s.spot(m, px, py), s.screen(a.x, a.y), s.screen(a.x + a.w, a.y + a.h)
  p[0].between?(q[0] - 1, r[0] + 1) && p[1].between?(q[1] - 1, r[1] + 1) } } }
check "both ends of every line are on their areas", inside
iv = lambda { |n| s.instance_variable_get(n) }
# The lines are strips, stretched and turned. Follow each one from its start.
off = []; many = []
Scene_WorldMap::ZOOMS.each_index do |z|
  s.instance_variable_set(:@zoom, z); s.redraw
  want = iv[:@links].map { |id, x, y, to, tx, ty| s.on_the_screen(*(s.spot(id, x, y) + s.spot(to, tx, ty))) }.compact
  have = iv[:@lines].select { |l| l.visible }
  many << have.size; off << [z, want.size, have.size] unless want.size == have.size
  want.zip(have).each do |(x1, y1, x2, y2), l|
    turn = -l.angle * Math::PI / 180; long = l.zoom_x * l.bitmap.width
    ends = [l.x, l.y, l.x + Math.cos(turn) * long, l.y + Math.sin(turn) * long]
    off << [z, ends] unless ends.zip([x1, y1, x2, y2]).all? { |a, b| (a - b).abs <= 1.5 } && ends.each_slice(2).all? { |a, b| a.between?(-2, 642) && b.between?(-2, 482) }
  end
end
s.instance_variable_set(:@zoom, 2); s.redraw
check "lines start and end where they should, at every zoom (#{many.inspect})#{off.empty? ? '' : ": #{off.first(3).inspect}"}", off.empty? && many[0] > 100
pairs = W::EXITS.map { |id, l| l.map { |e| [id, e[2]].sort } }.flatten(1).uniq.select { |a, b| (W.shown & [a, b]).size == [a, b].uniq.size }
check "  one for every two areas that lead to each other", iv[:@links].size == pairs.size
check "opens on where you are", iv[:@picked] == 2 && iv[:@marker].visible
check "ending areas are hidden", W.shown.none? { |i| A[i].ending } && W.shown.size < A.size
2000.times { press.call; s.update; break if iv[:@sprites].size == W.shown.size }
check "small pictures all get made", iv[:@sprites].size == W.shown.size
# Everywhere can be reached with the arrows.
seen = { 2 => 1 }; todo = [2]
while (id = todo.shift)
  s.instance_variable_set(:@picked, id)
  [[1, 0], [-1, 0], [0, 1], [0, -1]].each { |dx, dy| n = s.neighbour(dx, dy); (seen[n] = 1; todo << n) if n && !seen[n] }
end
check "the arrows reach every area", seen.size == W.shown.size
s.instance_variable_set(:@picked, 2)
press.call(:RIGHT); s.update; to = iv[:@picked]; press.call(:A); s.update
check "arrows pick another area, Shift goes back", to != 27 && iv[:@picked] == 2
3.times { press.call(:L); s.update }; lo = iv[:@zoom]; 6.times { press.call(:R); s.update }
check "Q and W zoom", lo == 0 && iv[:@zoom] == Scene_WorldMap::ZOOMS.size - 1

have = File.exist?('Graphics/Tilesets') || Dir[File.join(GFX, 'Tilesets', '*')].any?
if have
  press.call(:C); s.update; press.call
  check "no lines over the close-up", iv[:@lines].none? { |l| l.visible }
  5000.times { s.update; break if iv[:@painter].done? }
  check "the close-up gets finished", iv[:@painter].done? && iv[:@close].visible && !iv[:@under].visible
  mx, my = iv[:@marker].x + 8, iv[:@marker].y + 8
  ex = s.area_spot(24, 57)
  check "you're on the right tile", iv[:@marker].visible && (mx - ex[0]).abs <= 1 && (my - ex[1]).abs <= 1
  ok = true
  200.times { press.call([:LEFT, :RIGHT, :UP, :DOWN].sample, [:L, :R, nil, nil, nil].sample); s.update
    a, t = s.area, iv[:@tile]; x, y = s.area_spot(a.left, a.top, 0); x2, y2 = s.area_spot(a.left + a.width, a.top + a.height, 0)
    ok = false if (a.width * t >= 640 && (x > 1 || x2 < 639)) || (a.height * t >= 424 && (y > 29 || y2 < 451)) }
  check "moving around never leaves the area", ok
  press.call(:B); s.update; press.call
  check "Esc goes back to the whole map", iv[:@painter].nil? && iv[:@picked] == 2 && iv[:@lines].any? { |l| l.visible }
else
  puts "        close-up not tested: no Graphics/Tilesets here"
end
n = W.items(2).count { |i| !i[3] }; all = W.items(2).size
e = W::ITEMS[2].map { |i| i[2] }.find { |i| W.item_state(2, i) == :left }; $game_self_switches[[2, e, "A"]] = true
check "taking something ticks it off", W.items(2).count { |i| !i[3] } == n - 1 && s.count_text(2) == "#{n - 1} of #{all} items left"
(id, e), sw = W::TAKEN.first; was = W.item_state(id, e); $game_switches[sw] = true
check "so do the ones the game ticks with a switch", was != :done && W.item_state(id, e) == :done
all = iv[:@lines]; s.terminate
check "closing it leaves no lines behind", all.size > 0 && all.all? { |l| l.disposed? }
$game_map.setup(48); s = open.call
check "on the way to an ending, its areas show", W.shown.size == A.size && iv
$game_map.setup(100); s2 = open.call; s2.update
check "somewhere that isn't on the map: no marker, no crash", W.here.nil? && !s2.instance_variable_get(:@marker).visible
s2.terminate
$game_map.setup(2); n = $BITMAPS.size; s3 = open.call; s3.update
check "opened again: the small pictures are still there", $BITMAPS.size - n <= 5 && s3.instance_variable_get(:@sprites).size == W.shown.size
finish
