# Safe Falls (God Mode) and Trap Warnings with every deadly drop, pendulum and
# trap in the game's maps; Free Skills, No Cooldowns and Level Up Anywhere.
require_relative 'harness'
require_relative 'real_keys'
require_relative 'talk'
class Scene_MenuBase; def create_background; end; def dispose_background; end; end
def god(on, safe = true); GodMode.instance_variable_set(:@enabled, on); set(GodMode, safe, :SAFE_FALLS); end
MAPS = Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].map { |f| f[/\d+(?=\.)/].to_i }.sort
# Every page that kills you on the map, found without the mods' own code.
def pages; MAPS.each { |m| load_data(File.join(Cfg::DATA_COPY, 'Map%03d.rvdata2' % m)).events.sort.each { |i, e| e.pages.each_with_index { |p, n| yield m, i, n, p, e } } }; end
calls = lambda { |list, id| list.any? { |c| c.code == 117 && c.parameters[0] == id } }
drops, asked, pendulums, traps = [], [], [], []
pages do |m, i, n, p, e|
  if calls[p.list, 53] then (p.trigger == 3 ? nil : (p.list.any? { |c| c.code == 102 } ? asked : drops) << [m, i, n]) end
  pendulums << [m, i, n] if p.list.any? { |c| c.code == 121 && c.parameters == [94, 94, 0] }
  traps << [m, i, n] if calls[p.list, 56]
end
puts "#{drops.size} drops, #{asked.size} you choose, #{pendulums.size} pendulums, #{traps.size} traps"
# Runs a page for real, moving whoever it moves. Where did it leave you?
def run_page(m, i, n)
  list = $game_map.events[i].instance_variable_get(:@event).pages[n].list
  it = $game_map.interpreter; it.clear; it.setup(list, i)
  1500.times do
    $game_map.interpreter.update
    $game_message.clear
    $game_player.update_move while $game_player.moving?
    ($game_map.events.values + [$game_player]).each { |c| c.balloon_id = c.animation_id = 0; c.update if c.move_route_forcing }
    if $game_player.transfer? then $game_player.perform_transfer; return :moved; end
    break unless it.running?
  end
  it.running? ? :stuck : :done
end
# Stands next to a drop, as if you'd walked there; then onto it.
def approach(e)
  spot = [[0, 1], [0, -1], [1, 0], [-1, 0], [0, 2], [0, -2]].map { |dx, dy| [e.x + dx, e.y + dy] }.find { |x, y| $game_map.valid?(x, y) && $game_map.events_xy(x, y).none? { |o| GodMode.deadly?(o.list) } } or return
  $game_player.moveto(*spot); $game_player.set_direction(8); $game_map.interpreter.clear; $game_player.update
  $game_player.moveto(e.x, e.y); spot
end
puts "== Safe falls"
map_scene
[[true, true], [true, false], [false, true]].each do |on, safe|
  wrong = []
  drops.each do |m, i, n|
    fresh(m); god(on, safe); $game_party.gain_gold(500)
    spot = approach($game_map.events[i]); died = $game_variables[39]
    r = run_page(m, i, n); q = $game_player
    ok = if on && safe
      r == :done && [q.x, q.y] == spot && $game_map.map_id == m && $game_variables[39] == died && $game_party.gold == 500 && q.direction == 8 && !q.through && q.move_speed < 6 && q.move_speed >= 3 && $game_map.screen.brightness == 255
    else
      $game_variables[39] == died + 1
    end
    wrong << [m, i, r, [q.x, q.y], spot, q.move_speed, q.through, $game_map.screen.brightness] unless ok
  end
  check "God Mode #{on ? 'on' : 'off'}, Safe falls #{safe ? 'on' : 'off'}: all #{drops.size} drops #{on && safe ? 'put you back where you stood, nothing lost' : 'kill you as normal'} #{wrong.first(4).inspect unless wrong.empty?}", wrong.empty? && drops.size > 80
end
god(true); walks = drops.map { |m, i, _| m }.uniq.map do |m|
  # From a tile next to a drop that you can really walk onto it from.
  fresh(m); x, y, d = drops.select { |a, _, _| a == m }.map { |_, i, _| $game_map.events[i] }.product([[2, 0, -1], [8, 0, 1], [4, 1, 0], [6, -1, 0]]).map { |e, (d, dx, dy)| [e.x + dx, e.y + dy, d] }
    .find { |x, y, d| $game_map.valid?(x, y) && $game_map.events_xy(x, y).empty? && $game_player.passable?(x, y, d) }
  next [m, :none] unless x
  $game_map.events.each_value { |e| e.erase if e.list && e.list.any? { |c| c.code == 301 } }   # nobody comes to fight you meanwhile
  $game_player.moveto(x, y); $game_player.set_direction(d); $game_map.update; $game_player.update
  $game_player.move_straight(d); far = 0
  900.times { $game_map.update(true); $game_player.update; $game_message.clear; far = [far, ($game_player.y - y).abs].max; $game_player.perform_transfer if $game_player.transfer? }
  [m, far, [$game_player.x, $game_player.y] == [x, y] && !$game_map.interpreter.running? && $game_variables[39] == 0]
end
check "really walking into one on every map with drops: down you go, then back where you stood #{walks.inspect}", walks.all? { |_, far, ok| far == :none || (far > 5 && ok) } && walks.count { |w| w[2] } > 3
wrong = asked.uniq.reject do |m, i, n|
  fresh(m); approach($game_map.events[i]); $game_player.update
  it = $game_map.interpreter; it.clear; it.setup($game_map.events[i].instance_variable_get(:@event).pages[n].list, i)
  r = 3000.times do
    it.update; $game_message.choice_proc.call(1) if $game_message.choice?; $game_message.clear
    ($game_map.events.values + [$game_player]).each { |c| c.balloon_id = c.animation_id = 0; c.update if c.move_route_forcing }
    break :over if $game_variables[39] > 0 || !it.running?
  end
  $game_variables[39] == 1
end
check "a death you choose yourself stays one (#{asked.uniq.size}) #{wrong.inspect}", wrong.empty? && !asked.empty?

[true, false].each do |on|
  god(on); bad = pendulums.reject { |m, i, n| fresh(m); e = $game_map.events[i]; e.start; e.starting == !on }
  check "God Mode #{on ? 'on: none of the' : 'off: all'} #{pendulums.size} pendulums hit you #{bad.first(3).inspect unless bad.empty?}", bad.empty?
end
god(true, false); fresh(142); e = $game_map.events[5]; e.start; check "  nor without 'Safe falls'... they do", e.starting
[[true, 1], [true, 400], [false, 1]].each do |on, hp|
  bad = traps.reject do |m, i, n|
    fresh(m); god(on); $game_party.leader.instance_variable_set(:@hp, hp); $game_player.moveto(1, 1); $game_player.update
    run_page(m, i, n); d = $game_variables[39]; $game_map.map_id
    on ? d == 0 && $game_party.leader.hp == hp && [$game_player.x, $game_player.y] == [1, 1] : d == 1
  end
  check "traps with God Mode #{on ? 'on' : 'off'} at #{hp} HP#{on ? ': nothing happens' : ': they kill you'} (#{traps.size}) #{bad.first(3).inspect unless bad.empty?}", bad.empty?
end

puts "== Trap Warnings"
want = { :drop => drops, :deadly => pendulums, :trap => traps }
wrong = []
pages do |m, i, n, p, e|
  k = want.keys.find { |t| want[t].include?([m, i, n]) }
  k = nil if ![1, 2].include?(p.trigger)
  got = TrapWarnings.kind(p.list, p.trigger)
  wrong << [m, i, n, k, got] if k != got
end
check "it finds every one of them; besides those only what takes HP by itself: #{wrong.map { |w| w[0, 3].join(':') }.join(' ')}", wrong.size <= 4 && wrong.all? { |m, i, n, k, got| k.nil? && got == :trap }
fresh(1); god(false); set(TrapWarnings, true); marks = TrapMarks.new
seen = lambda { marks = TrapMarks.new; marks.update; marks.instance_variable_get(:@marks).select(&:visible).size }
$game_player.moveto(20, 30); near = $game_map.events.values.count { |v| TrapWarnings.kind_of(v) && [(v.x - 20).abs, (v.y - 30).abs].max <= 5 }
check "within 5 steps: #{near} marks", seen.call == near && near > 5
$game_player.moveto(20, 5); check "  far away: none", seen.call == 0
$game_player.moveto(20, 30); set(TrapWarnings, 3, :DISTANCE); a = seen.call; set(TrapWarnings, 20, :DISTANCE); b = seen.call; check "  'Distance' counts (#{a}, #{b})", a < near && b > near; set(TrapWarnings, 5, :DISTANCE)
set(TrapWarnings, false, :SHOW_DROPS); check "  'Deadly drops' off: none", seen.call == 0; set(TrapWarnings, true, :SHOW_DROPS)
$game_party.leader.force_change_equip($game_party.leader.equip_slots.index(4), $data_armors[101])
check "  none with the #{$data_armors[101].name}, which the game lets you survive with", TrapWarnings.cat_ring? && seen.call == 0
fresh(142); $game_player.moveto(18, 41); c = seen.call; s = marks.instance_variable_get(:@marks).first
v = $game_map.events[8]; x = s.x; v.instance_variable_set(:@real_x, v.real_x - 1); 1.times { marks.update }
check "pendulums: #{c} marked, and a mark moves with it", c > 1 && marks.instance_variable_get(:@marks).any? { |q| q.x == v.screen_x - 16 }
fresh(39); $game_player.moveto(10, 19); check "the hidden traps of Mushroom Village: #{c = seen.call}", c == 4

puts "== Free Skills and No Cooldowns"
[FreeSkills, NoCooldowns].each { |m| set(m, false) }
fresh(2); me = $game_party.leader; me.change_level(50, false); $game_party.add_actor(67); pal = $game_party.members[1]
$game_party.instance_variable_set(:@in_battle, true); BattleManager.setup(3, true, true); foe = $game_troop.members[0]
state = lambda { |x| [x.hp, x.mp, x.tp, $game_party.gold] }
[me, pal].each do |who|
  paid = free = 0; bad = []
  $data_skills.compact.each do |sk|
    next if sk.name.empty?
    [false, true].each do |on|
      set(FreeSkills, on); who.instance_variable_set(:@hp, who.mhp); who.instance_variable_set(:@mp, who.mmp); was = state[who]
      costs = [who.skill_mp_cost(sk), who.skill_tp_cost(sk), who.skill_hp_cost(sk)]
      who.pay_skill_cost(sk); lost = state[who] != was
      on ? (bad << sk.id if lost || costs != [0, 0, 0]; free += 1) : (paid += 1 if lost)
    end
  end
  check "#{who.name}: #{paid} of #{free} skills cost something, none with it on", paid > 300 && paid < free && bad.empty?
end
sk = $data_skills.compact.find { |s| s.mp_cost > 0 && s.stypes.nil? rescue s.mp_cost > 10 && s.required_wtype_id1 == 0 && s.occasion < 2 }
me.learn_skill(sk.id); me.instance_variable_set(:@mp, 0)
allow = lambda { me.skill_cost_payable?(sk) }
set(FreeSkills, false); a = allow.call; set(FreeSkills, true); check "with 0 MP: no, then yes", !a && allow.call
set(FreeSkills, true); foe.instance_variable_set(:@mp, 50); foe.pay_skill_cost(sk); check "enemies still pay", foe.mp < 50 || foe.mmp == 0
cold = $data_skills.compact.select(&:cool_time)
[me, pal, foe].each do |who|
  r = [false, true].map { |on| set(NoCooldowns, on); cold.count { |s| who.count_cool_time(s); who.skill_cooling?(s) } }
  check "#{who.name}: #{r[0]} skills cooling down, #{r[1]} with it on", r == [cold.size, who.actor? ? 0 : cold.size]
end
set(NoCooldowns, false); check "off again in the same battle: they cool down as they would have", me.skill_cooling?(cold[0])
$game_party.instance_variable_set(:@in_battle, false); [FreeSkills, NoCooldowns].each { |m| set(m, false) }

puts "== Level Up Anywhere"
def key(*keys); keys.each { |k| s = SceneManager.scene; next if s.is_a?(Scene_Map); $HELD = []; Input.update; $HELD = [k]; s.update; $HELD = []; 3.times { s.update if SceneManager.scene.equal?(s) } }; end
def show; map_scene; $HELD = []; Input.update; SceneManager.call(Scene_LevelAnywhere); s = SceneManager.scene; s.start; s; end
def texts(s); s.instance_variable_get(:@window).contents.ops.select { |o| o[0] == 'text' }.map { |o| o[5].to_s }; end
stats = lambda { |a| [a.level, a.exp, (0..7).map { |i| a.param(i) }, a.skills.map(&:id), a.hp, $game_party.gold] }
# The game's own level up, by offering souls to Node (common event 35) or Mabel (287).
own = lambda { |id, souls| it = Game_Interpreter.new; it.setup($data_common_events[id].list, 0); 2000.times { it.update; $game_variables[26] = souls if $game_message.num_input?; $game_message.clear; $game_player.animation_id = 0; break unless it.running? } }
wrong = []
[[2, 35], [5, 35], [9, 287], [11, 287]].each do |id, ce|
  [[1, 0, 1], [1, 17, 4], [20, 0, 3], [60, 999, 12], [99, 0, 5], [150, 50, 2]].each do |level, extra, n|
    both = [true, false].map do |mine|
      fresh(2); $game_party.remove_actor(2); $game_party.add_actor(id); $game_variables[14] = id; $game_switches[676] = id == 11
      a = $game_party.leader; a.change_level(level, false); a.change_exp(a.exp + [extra, a.next_level_exp - a.exp - 1].min, false); $game_party.gain_gold(90_000_000)
      souls = LevelAnywhere.cost(a, n); told = LevelAnywhere.preview(a, n)
      told = [told.level, (0..7).map { |i| told.param(i) }, told.skills.map(&:id)]
      if mine then raise unless LevelAnywhere.level_up(a, n) else own[ce, souls] end
      a.hp = 1 if ce == 287   # Mabel also heals you
      r = stats[a]; wrong << [:preview, id, level, n] if told != [r[0], r[2], r[3]]
      wrong << [:level, id, level, n, r[0]] if r[0] != level + n
      r
    end
    wrong << [id, level, extra, n, both.map { |b| [b[0], b[1], b[5]] }] if both[0] != both[1]
  end
end
check "24 level ups: same souls, stats and skills as with Node or Mabel (who also heals you), and as shown before paying #{wrong.first(3).inspect unless wrong.empty?}", wrong.empty?
fresh(2); a = $game_party.leader; c = [1, 2, 3].map { |n| LevelAnywhere.cost(a, n) }; $game_party.gain_gold(c[1] + 1)
s = show; t = texts(s); check "Enter opens on 1 level: #{t.last(2).first}", t.any? { |x| x.include?("Costs #{c[0]} souls") }
key(:RIGHT, :RIGHT); check "  Right: 2 at most, for #{c[1]}", texts(s).any? { |x| x.include?("Costs #{LevelAnywhere.number(c[1])} ") }
key(:DOWN); check "  Down: back to 1", s.instance_variable_get(:@n) == 1; key(:UP); lv = a.level; key(:C)
check "  Enter: level #{a.level}, #{$game_party.gold} soul left", a.level == lv + 2 && $game_party.gold == 1 && texts(s).any? { |x| x.include?("Level #{a.level} reached") }
key(:C); check "  Enter again does nothing", a.level == lv + 2 && $game_party.gold == 1
key(:B); check "  Esc closes it", SceneManager.scene.is_a?(Scene_Map)
s = show; check "too few souls: #{texts(s).find { |x| x.include?('next level') }}", texts(s).any? { |x| x.include?("next level costs") }; key(:C); check "  no level", a.level == lv + 2
a.change_level(a.max_level, false); $game_party.gain_gold(9_000_000); s = show; check "at level #{a.level}: #{texts(s).find { |x| x.include?('highest') }}", texts(s).any? { |x| x.include?('highest') }; key(:RIGHT, :C); check "  nothing paid", $game_party.gold == 9_000_001
$game_party.remove_actor(2); $game_party.add_actor(67); s = show; check "as someone else: #{texts(s).first}", texts(s).size == 1; key(:C, :UP, :B); check "  Esc closes it", SceneManager.scene.is_a?(Scene_Map)
finish
