# SEN Anywhere and Shop Anywhere, with the game's own data, windows and real
# key presses.
require_relative 'harness'
require_relative 'real_keys'
require_relative 'talk'
class Scene_MenuBase; def create_background; end; def dispose_background; end; end
def key(*keys); keys.each { |k| s = SceneManager.scene; next if s.is_a?(Scene_Map); $HELD = []; Input.update; $HELD = [k]; s.update; $HELD = []; 3.times { s.update if SceneManager.scene.equal?(s) } }; end
def show(klass); map_scene; $HELD = []; Input.update; SceneManager.call(klass); s = SceneManager.scene; s.start; s; end
def win(s, n); s.instance_variable_get(n); end
def on_map?; SceneManager.scene.is_a?(Scene_Map); end
def texts(w); w.contents.ops.select { |o| o[0] == 'text' }.map { |o| o[5] }.join(' | '); end
[NoHScenes, NoSenLoss, SkeletonKey].each { |m| set(m, false) }
SEN = 38
sen = lambda { [$game_variables[SEN], $game_party.gold, item(62)] }
row = lambda { |s, text| l = win(s, :@command_window); l.select((0...l.item_max).find { |i| l.command_name(i).include?(text) }) }

puts "SEN Anywhere"
fresh(2); var(SEN, 40); $game_party.gain_gold(12_000)
s = show(Scene_SenAnywhere); key(:C); check "before you've been to a shop: nothing (#{SenAnywhere.problem})", sen.call == [40, 12_000, 0]
key(:B); check "  Esc closes it", on_map?
$game_map.setup(12); map_scene; talk(7, "Buy Medicine") rescue nil; map_scene
s = show(Scene_SenAnywhere); key(:C)
check "once you've opened the doll's shop, Enter takes one for 1,000", sen.call == [70, 11_000, 0]
check "  the same +30 and price as the game's own", $data_common_events[45].list.any? { |c| c.parameters == [SEN, SEN, 1, 0, SenAnywhere::RAISES] } && $data_items[62].price == 1000
$game_party.gain_item($data_items[62], 2); var(SEN, 5); $game_switches[15] = true
s = show(Scene_SenAnywhere); row[s, "Take 4"]; t = win(s, :@command_window).command_name(1); key(:C)
check "from 5, all at once (#{t}): the 2 you have, then 2 new ones", sen.call == [125, 9000, 0] && t.include?("for 2,000")
check "  the game's own switches follow", [14, 15, 16].none? { |i| $game_switches[i] }
key(:UP, :UP, :C); check "  nothing more above 100", sen.call == [125, 9000, 0] || on_map?
s = show(Scene_SenAnywhere); check "  no Gear of Madness, no such rows", win(s, :@command_window).item_max == 3
$game_party.gain_item($data_items[88], 1); s = show(Scene_SenAnywhere); row[s, "to 0"]; key(:C)
check "the Gear of Madness sets it to 0, for free", sen.call == [0, 9000, 0] && [14, 15, 16].all? { |i| $game_switches[i] } && item(88) == 1
row[s, "to 100"]; key(:C); check "  and to 100", sen.call == [100, 9000, 0] && [14, 15, 16].none? { |i| $game_switches[i] }
same = [30, 0, 100, 71, 70, 31, -5].all? { |n| SenAnywhere.sen = n; a = [14, 15, 16].map { |i| $game_switches[i] }; Game_Interpreter.new.operate_variable(SEN, 0, n); a == [14, 15, 16].map { |i| $game_switches[i] } }
check "  the switches are what the game would set", same
var(SEN, 50); ss(12, 7, "A"); SenAnywhere.look; check "the doll is gone: the Old Sheep still sells", SenAnywhere.problem.nil?
sw(484); SenAnywhere.look; check "  both gone: #{SenAnywhere.problem}", SenAnywhere.most == 0
$game_party.gain_item($data_items[62], 1); check "  what you have still works", SenAnywhere.most == 1; $game_party.lose_item($data_items[62], 1)
set(SenAnywhere, true, :WITHOUT_SELLER); check "  'Without a seller' too", SenAnywhere.most == 9; set(SenAnywhere, false, :WITHOUT_SELLER)
fresh(2); set(SenAnywhere, true, :WITHOUT_SELLER); var(SEN, 40); $game_party.gain_gold(900); check "too few souls: #{SenAnywhere.problem}", SenAnywhere.problem.include?("1,000") && !SenAnywhere.take(1); set(SenAnywhere, false, :WITHOUT_SELLER)

puts "Shop Anywhere"
S = ShopAnywhere
names = lambda { S.open_shops.map { |x, g| g ? x.name : "(#{x.name})" } }
goods = lambda { |n| S.goods(S::SELLERS.find { |x| x.name == n }) }
fresh(2); check "new game: nobody", names.call.empty?
s = show(Scene_ShopAnywhere); key(:C); check "  an empty list doesn't crash, Esc closes it", !on_map? && (key(:B); on_map?)
sw(51); check "the Polar Bear after the first talk", names.call == ["Polar Bear"]
a = [0, 1, 3, 7, 12].map { |n| var(11, n); goods["Polar Bear"][0].size }
check "  his goods grow with the story: #{a.inspect}", a == [3, 7, 10, 17, 21]

# Every seller's shop against the one you get by talking to them: all the
# ways through the conversation, in many states of the story.
DATA_BEFORE = []
KEEP = lambda { DATA_BEFORE.map { |o, v, _| [o, v, o.instance_variable_get(v).dup] } }
# Some say something else first, once: then talk to them again.
def talked(map, id, times = 5)
  start = DATA_BEFORE.dup
  times.times do
    found = shops_of(map, id)
    return found unless found.empty?
    DATA_BEFORE.each { |o, v, d| o.instance_variable_set(v, d.dup) }
    $game_map.setup(map); return [] unless ev(id) && ev(id).list
    play_event(ev(id).list, id, 0, 1500) { !SceneManager.scene.is_a?(Scene_Map) }
    DATA_BEFORE.replace(KEEP.call)
  end
  []
ensure
  DATA_BEFORE.replace(start)
end
def shops_of(map, id)     # all shops this event opens: [[goods, only buy?], ...]
  found = []; ways = [[]]; tried = 0
  while (way = ways.shift) && (tried += 1) < 200
    DATA_BEFORE.each { |o, v, d| o.instance_variable_set(v, d.dup) }
    $game_map.setup(map); map_scene
    list = ev(id) && ev(id).list or return []
    it = Game_Interpreter.new; it.setup(list, id); given = []
    1500.times do
      it.update
      if $game_message.choice?
        n = way[given.size]
        if n.nil?      # a new question: the first answer now, the others later
          (1...$game_message.choices.size).each { |k| ways << given + [k] } if given.size < 4
          n = 0
        end
        given << n; $game_message.choice_proc.call(n)
      end
      $game_message.clear; $game_player.instance_variable_set(:@transferring, false)
      ($game_map.events.values + [$game_player]).each { |c| c.balloon_id = c.animation_id = 0; c.update if c.move_route_forcing }
      scene = SceneManager.scene
      found << [win(scene, :@goods), win(scene, :@purchase_only)] if scene.is_a?(Scene_Shop)
      break if !it.running? || !scene.is_a?(Scene_Map)
    end
  end
  found.uniq
end
wrong = []; seen = Hash.new(0); srand 7
COV = { 68 => 157, 69 => 169, 72 => 216, 73 => 384, 74 => 397, 75 => 419 }
10.times do |round|
  fresh(2); $game_party.gain_gold(9_000_000)
  var(11, [1, 5, 3, 8, 12, 2, 6, 10, 4, 7][round]); var(SEN, round % 4 == 3 ? 20 : 100); $game_switches[15] = round % 4 == 3
  sw(51); sw(176); sw(221); sw(420); sw(524) if round.even?
  COV.each { |v, c| sw(c); var(v, 1 + round % 3) }
  { [101, 9] => "A", [62, 84] => "A", [80, 14] => "A", [137, 7] => "A", [156, 25] => "C", [94, 7] => "B", [318, 11] => "A" }.each { |(m, i), c| ss(m, i, c) }
  sw([484, 427, 230, 173, 501][round / 2]) if round > 4
  S::SELLERS.each { |x| S.log[x.name] = true }
  DATA_BEFORE.replace([[$game_switches, :@data], [$game_variables, :@data], [$game_self_switches, :@data]].map { |o, v| [o, v, o.instance_variable_get(v).dup] })
  S::SELLERS.each do |x|
    mine = S.goods(x)
    theirs = x.spots.map { |m, i| talked(m, i) }.flatten(1)
    DATA_BEFORE.each { |o, v, d| o.instance_variable_set(v, d.dup) }
    seen[x.name] += 1 if mine
    others = S::SELLERS.select { |y| y.spots == x.spots && y != x }.map { |y| S.goods(y) }
    ok = mine ? theirs.include?(mine) : (theirs - others).empty?
    wrong << [round, x.name, mine && mine[0].size, theirs.map { |g| g[0].size }] unless ok
  end
end
check "each shop is the one you get by talking to them, in 10 states of the story#{wrong.empty? ? '' : ": #{wrong.size} #{wrong.first(6).inspect}"}", wrong.empty?
check "  and all #{S::SELLERS.size} were open in some of them#{(S::SELLERS.map(&:name) - seen.keys).inspect unless seen.size == S::SELLERS.size}", seen.size == S::SELLERS.size

fresh(2); sw(51); var(11, 1); var(SEN, 100); $game_party.gain_gold(1_000_000)
map_scene; $game_map.setup(45); talk(11, "I want black souls") rescue nil
check "Hein once you've been in his shop", names.call == ["Polar Bear", "Hein"]
$game_map.setup(2); s = show(Scene_ShopAnywhere); key(:DOWN, :C)
check "Down, Enter opens his", SceneManager.scene.is_a?(Scene_Shop) && win(SceneManager.scene, :@goods)[0][0, 4] == [0, 17, 1, 10_000]
s = SceneManager.scene; s.start; had = item(17); key(:C, :C, :C); check "  and you can buy there", item(17) == had + 1
4.times { key(:B) if SceneManager.scene.equal?(s) }
s = SceneManager.scene; check "  Esc goes back to the list", s.is_a?(Scene_ShopAnywhere); s.start
check "  on the same row", win(s, :@list_window).index == 1; key(:B); check "  Esc closes that", on_map?
sw(427); s = show(Scene_ShopAnywhere); key(:DOWN, :C)
check "gone: greyed out and closed", texts(win(s, :@list_window)).include?("Not selling now") && SceneManager.scene.equal?(s)
set(S, true, :GONE_TOO); check "  'Gone sellers too' opens it", names.call.include?("Hein"); set(S, false, :GONE_TOO)

puts "Finding an item"
fresh(2); var(11, 12); var(SEN, 100); sw(51); sw(176); ss(101, 9, "A"); %w[Hein Old\ Sheep The\ doll Clown].each { |n| S.log[n] = true }
stock = S.stock; all = Hash.new { |h, k| h[k] = [] }
S.open_shops.each { |x, g| next unless g; g[0].each { |k, id, sp, pr, _| i = [$data_items, $data_weapons, $data_armors][k][id]; all[i] << [sp == 0 ? i.price : pr, x.name] if i && !i.name.empty? } }
check "all #{stock.size} things on sale are listed", stock.map { |i, _| i }.sort_by { |i| [i.class.name, i.id] } == all.keys.sort_by { |i| [i.class.name, i.id] } && stock.size > 30
check "  each with who sells it cheapest", stock.all? { |i, w| w[0][0] == all[i].map(&:first).min && w.map { |x| x[1].name }.uniq.sort == all[i].map(&:last).uniq.sort }
$game_party.gain_gold(1_000_000)
s = show(Scene_ShopAnywhere); key(:UP, :C); s2 = SceneManager.scene; check "Up, Enter opens it", s2.is_a?(Scene_ShopSearch); s2.start
l = win(s2, :@stock_window); key(:RIGHT); check "  Right goes to the next letter", l.item.name[0, 1].downcase != stock[0][0].name[0, 1].downcase
key(:LEFT); check "  Left back", l.index == 0
key(:DOWN, :DOWN); w = l.ways[0]; i = l.item; key(:C)
check "  Enter opens the shop of #{w[1].name} for #{i.name}", SceneManager.scene.is_a?(Scene_Shop) && win(SceneManager.scene, :@goods).any? { |k, id, *_| [$data_items, $data_weapons, $data_armors][k][id] == i }
s = SceneManager.scene; s.start; s.return_scene; s2 = SceneManager.scene; s2.start; check "  Esc goes back to the same item", s2.is_a?(Scene_ShopSearch) && win(s2, :@stock_window).item == i
key(:B); s = SceneManager.scene; s.start; check "  then to the sellers, then out", s.is_a?(Scene_ShopAnywhere) && (key(:B); on_map?)

puts "Hotkeys"
fresh(2)
[[SenAnywhere, :senanywhere_check_open, Scene_SenAnywhere], [S, :shopanywhere_check_open, Scene_ShopAnywhere]].each do |m, look, klass|
  open = lambda { |*keys| map_scene; s = SceneManager.scene; press_here(*keys); s.send(look); SceneManager.scene.is_a?(klass) }
  check "#{m}: its key opens it on the map", open.call(m::OPEN_KEY)
  check "  not with Shift or Ctrl", !open.call(0x10, m::OPEN_KEY) && !open.call(0x11, m::OPEN_KEY)
  $game_message.visible = true; check "  not during a conversation", !open.call(m::OPEN_KEY); $game_message.visible = false
  ModMenu.hotkeys = false; check "  not with the hotkeys off", !open.call(m::OPEN_KEY); ModMenu.hotkeys = true
end
Marshal.load(Marshal.dump($game_system)); check "the save still works", true
finish
