# Kill Confirm, Skeleton Key, Keep Everything, No SEN Loss and Free Upgrades:
# the game's own events and screens, each with the mod off and on.
require_relative 'harness'
require_relative 'real_keys'
require_relative 'talk'
class Scene_MenuBase; def create_background; end; def dispose_background; end; end
def win(s, n); s.instance_variable_get(n); end
NEW = [NoSenLoss, FreeUpgrades, SkeletonKey, KeepEverything, KillConfirm]
check "with the Mod Menu all start off, except Kill Confirm", NEW.map { |m| m.opt(:ENABLED) } == [false] * 4 + [true]
NEW.each { |m| set(m, false) }
[NoHScenes, GodMode].each { |m| m == GodMode ? m.set(false) : set(m, false) }
ALL = Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].sort.map { |f| m = f[/\d+(?=\.)/].to_i
  m == 29 ? [] : load_data(f).events.map { |i, e| e.pages.each_with_index.map { |pg, p| [m, i, p, pg.list, pg] } }.flatten(1) }.flatten(1) +
  $data_common_events.compact.map { |c| [2, 0, c.id, c.list, nil] }

puts "Skeleton Key"
KEY = SkeletonKey::KEY
doors = ALL.select { |_, _, _, _, pg| pg && pg.condition.item_valid && pg.condition.item_id == KEY }
state = lambda do |m, i, p|      # you'd need a key: does that page show, and what does it do to your keys?
  fresh(m, 1, 1); $game_party.gain_item($data_items[KEY], 1) if $with_key
  c = ev(i).instance_variable_get(:@event).pages[p].condition
  sw(c.switch1_id) if c.switch1_valid; sw(c.switch2_id) if c.switch2_valid; ss(m, i, c.self_switch_ch) if c.self_switch_valid
  shows = page(i) == p + 1
  if shows
    play_event(ev(i).list, i, 0, 3000) { $game_player.transfer? && ($game_player.instance_variable_set(:@transferring, false); false) }
  end
  [shows, item(KEY)]
end
$with_key = false; off = doors.map { |m, i, p| state.call(m, i, p) }
$with_key = true;  own = doors.map { |m, i, p| state.call(m, i, p) }
check "off: #{doors.size} doors stay shut without a key, and take one with it", doors.size > 15 && off.all? { |s, _| !s } && own.all? { |s, _| s } && own.count { |_, n| n == 0 } >= 14   # the rest look at which way you face
set(SkeletonKey, true)
$with_key = false; on = doors.map { |m, i, p| state.call(m, i, p) }
$with_key = true;  own = doors.map { |m, i, p| state.call(m, i, p) }
check "on: they all open without one, and yours is never used up", on.all? { |s, n| s && n == 0 } && own.all? { |s, n| s && n == 1 }
check "  the game's own data isn't changed", ev(doors.last[1]).instance_variable_get(:@event).pages[doors.last[2]].condition.item_valid
fresh(359); var(886, 4); r = talk(2, "Give him a Master Key") rescue r = $!.message
check "  you can give one away without having any (#{r})", r == :done && item(KEY) == 0
fresh(2, 24, 57); RouteFinder.origin = [2, 24, 57]; k = RouteFinder.route([:zone, "Prostitute's Hut"])
check "  Route Finder counts them as open", k[0] == :open
set(SkeletonKey, false); check "  and as closed when it's off", RouteFinder.route([:zone, "Prostitute's Hut"])[0] == :closed

puts "Keep Everything"
K = KeepEverything
taken = $data_common_events[201].list.select { |c| [126, 128].include?(c.code) && c.parameters[1] == 1 }
T_ITEMS = taken.select { |c| c.code == 126 }.map { |c| c.parameters[0] }; T_RINGS = taken.select { |c| c.code == 128 }.map { |c| c.parameters[0] }
cycle = lambda do |shelved|
  fresh(101, 11, 18); T_ITEMS.each { |i| $game_party.gain_item($data_items[i], 1) }; T_RINGS.each { |i| $game_party.gain_item($data_armors[i], 1) }
  shelved.each { |t| $game_party.lose_item($data_items[t], 1); ss(181, K::SHELVES[t], "A") }
  var(38, 3); var(11, 7); var(46, shelved.size); sw(459); map_scene
  it = Game_Interpreter.new; it.setup($data_common_events[201].list, 0)
  4000.times { it.update; $game_message.clear; $game_player.perform_transfer if $game_player.transfer?; break unless it.running? || it.instance_variable_get(:@list).nil? }
  [T_ITEMS.select { |i| item(i) > 0 }, T_RINGS.select { |i| armor(i) > 0 }]
end
check "shelves match Quest Tracker's", QuestTracker::TALES.all? { |t| K::SHELVES[t.item] == t.shelf }
check "  and the archive's own events", K::SHELVES.all? { |t, s| load_data('Data/Map181.rvdata2').events[s].pages[0].list.any? { |c| c.code == 126 && c.parameters[0, 2] == [t, 1] } }
check "off: all #{T_ITEMS.size} items and #{T_RINGS.size} rings are taken", cycle.call([]) == [[], []]
set(K, true); r = cycle.call([])
lost = T_ITEMS - r[0]
check "on: every tale stays", (K::TALES - r[0]).empty? && K::TALES.size > 30
check "  and the Train Ticket and the rings", r[0].include?(73) && r[1].sort == [87, 88, 141]
check "  what's still taken: #{lost.map { |i| $data_items[i].name }.join(', ')}", lost.sort == [69, 70, 74, 190, 191, 231, 232]
check "  story, SEN, shelves and bosses reset as always", $game_variables[11] == 0 && $game_variables[38] == 100 && $game_variables[46] == 0 && !$game_switches[459]
r = cycle.call(K::SHELVES.keys)
check "  tales from the shelves come back, one each", K::SHELVES.keys.all? { |t| item(t) == 1 } && K::SHELVES.keys.none? { |t| $game_self_switches[[181, K::SHELVES[t], "A"]] }
set(K, false, :KEY_ITEMS); r = cycle.call([]); check "  without key items: ticket and Edith's Ring go", !r[0].include?(73) && r[1].sort == [87, 88]; set(K, true, :KEY_ITEMS)
set(K, false, :FAIRY_TALES); check "  without tales: they go", (cycle.call([])[0] & K::TALES).empty?; set(K, true, :FAIRY_TALES)
set(K, false)

puts "No SEN Loss"
SEN = 38
sens = ALL.map { |m, i, p, l, _| l.select { |c| c.code == 122 && c.parameters[0] <= SEN && c.parameters[1] >= SEN }.map { |c| [l, c] } }.flatten(1)
one = lambda do |c, list = nil|
  it = Game_Interpreter.new; { :@params => c.parameters, :@indent => 0, :@list => list || [c], :@index => 0, :@branch => {} }.each { |k, v| it.instance_variable_set(k, v) }
  var(SEN, 50); var(206, 20); srand 1; it.command_122; $game_variables[SEN]
end
fresh(2)
own   = NoSenLoss::ITEM_EVENTS.map { |i| $data_common_events[i].list }
down  = sens.select { |l, c| one.call(c, l) < 50 }
sets  = down.select { |_, c| c.parameters[2] == 0 }
items = down.select { |l, c| own.any? { |x| x.equal?(l) } }
check "off: #{down.size} steps lower it, #{items.size} of them in items", down.size > 600 && items.size > 4
before = sens.map { |l, c| one.call(c, l) }
set(NoSenLoss, true)
after = sens.map { |l, c| one.call(c, l) }
wrong = sens.each_index.reject { |n| l, c = sens[n]; before[n] >= 50 || c.parameters[2] == 0 || own.any? { |x| x.equal?(l) } ? after[n] == before[n] : after[n] == 50 }
check "on: only the items and the story still do, raising it works#{wrong.empty? ? '' : ": #{wrong.size} wrong"}", wrong.empty?
set(NoSenLoss, false, :ITEMS)
check "  without 'items': only the #{sets.size} that set it", sens.count { |l, c| one.call(c, l) < 50 } == sets.size; set(NoSenLoss, true, :ITEMS)
used = lambda { |i| fresh(2); var(SEN, 80); $game_party.gain_item($data_items[i], 1); it = Game_Interpreter.new; $game_message.clear
  play_event($data_common_events[$data_items[i].effects.find { |e| e.code == 44 }.data_id].list, 0, 0); $game_variables[SEN] }
check "  a Black Soul you use costs 10", used.call(17) == 70
kill = lambda { fresh(12, 1, 1); var(SEN, 80); r = talk(9, "\\c[2]Kill\\c[0]", *[0] * 5); [$game_variables[SEN], $game_self_switches.instance_variable_get(:@data).select { |_, v| v }.size, r] }
a = kill.call; set(NoSenLoss, false); b = kill.call
check "  killing someone in the Mental Ward: #{b[0]} SEN off, #{a[0]} on, and gone both times", a[0] == 80 && b[0] < 80 && a[1] > 0 && a[1, 2] == b[1, 2]
note = lambda do
  $game_map.setup(12); it = Game_Interpreter.new; l = ev(9).instance_variable_get(:@event).pages[0].list; at = l.each_index.select { |i| l[i].code == 102 }.last
  { :@map_id => 12, :@event_id => 9, :@list => l, :@index => at }.each { |k, v| it.instance_variable_set(k, v) }; ChoiceNotes.read(it, l[at].parameters); ChoiceNotes.notes.values.flatten(1).map(&:first)
end
a = note.call; set(NoSenLoss, true); b = note.call; set(NoSenLoss, false)
check "  Choice Notes knows: #{a.inspect} off, #{b.inspect} on", a.any? { |t| t =~ /-\d+ SEN/ } && b.none? { |t| t =~ /-\d+ SEN/ }

puts "Free Upgrades"
W = WD_itemsynthesis_ini::W_recipe
own = Marshal.dump(W)
make = lambda do |id, ore|       # Enter through the game's own screen; gives [made?, weapon left?, ore left]
  fresh(101); base = W[id][1..-1].find { |k, _, _| k == "W" }[1]
  Game_Interpreter.new.w_recipe_switch_on(id)
  $game_party.gain_item($data_weapons[base], 1); W[id][1..-1].each { |k, i, n| $game_party.gain_item($data_items[i], n) if k == "I" } if ore
  map_scene; SceneManager.call(Scene_ItemSynthesis); s = SceneManager.scene; s.start
  l = win(s, :@list_window); s.on_category_ok; l.category = :weapon; at = win(l, :@data).index($data_weapons[id]) or return [:not_listed, id]
  l.select(at); can = l.current_item_enabled?
  if can then s.on_list_ok; most = s.max_buy; s.do_syntetic(1) if most >= 1 end
  s.terminate
  [$game_party.item_number($data_weapons[id]) == 1, $game_party.item_number($data_weapons[base]), W[id][1..-1].select { |k, _, _| k == "I" }.map { |_, i, _| item(i) }.inject(0, :+)]
end
ids = (0...W.size).select { |i| W[i] }
pick = [102, 111, 262, ids.find { |i| W[i].flatten.include?(25) }, ids.last]
r = pick.map { |i| [make.call(i, false), make.call(i, true)] }
check "off: nothing without ore, and it's used up", r.all? { |a, b| a == [false, 1, 0] && b == [true, 0, 0] }
set(FreeUpgrades, true)
r = pick.map { |i| [make.call(i, false), make.call(i, true)] }
check "on: made without ore, and yours stays", pick.zip(r).all? { |i, (a, b)| a == [true, 0, 0] && b[0, 2] == [true, 0] && b[2] == W[i][1..-1].select { |k, _, _| k == "I" }.map(&:last).inject(0, :+) }
check "  all #{ids.size} recipes only need the weapon then", ids.all? { |i| f = FreeUpgrades.free(W[i]); f.size == 2 && f[1][0] == "W" }
check "  the game's recipes aren't changed", Marshal.dump(W) == own
fresh(101); ids.each { |i| Game_Interpreter.new.w_recipe_switch_on(i) }; map_scene; SceneManager.call(Scene_ItemSynthesis); s = SceneManager.scene; s.start; s.on_category_ok
check "  without the weapon there's still nothing to make", win(s, :@list_window).instance_variable_get(:@makable).values.none?; s.terminate
set(FreeUpgrades, false)

puts "Kill Confirm"
class Cw < Window_ChoiceList; def initialize; super(Struct.new(:y, :height) { def on_show_fast; end }.new(360, 120)); end; end
kills = ALL.map { |m, i, _, l, _| l.each_index.select { |n| l[n].code == 102 }.map { |n| [m, i, l, n] } }.flatten(1)
ask = lambda do |m, i, l, n|
  $game_map.instance_variable_set(:@map_id, m); $game_message.clear
  it = Game_Interpreter.new; { :@map_id => m, :@event_id => i, :@list => l, :@index => n, :@indent => l[n].indent, :@branch => {} }.each { |k, v| it.instance_variable_set(k, v) }
  it.setup_choices(Marshal.load(Marshal.dump(l[n].parameters)))
  w = Cw.new; w.start; w.openness = 255; [w, it]
end
press = lambda { |w, k| $HELD = []; Input.update; $HELD = [k]; Input.update; w.update; $HELD = []; Input.update }
at = lambda { $game_message.choices.index { |t| KillConfirm.kill?(t) } }
done = lambda { |it, l, n| it.instance_variable_get(:@branch)[l[n].indent] }
want = {}; kills.each { |k| ask.call(*k); (x = at.call) && $game_message.choice_enables[x] != false or next; w, it = ask.call(*k); w.select(at.call); press.call(w, :C); want[k] = done.call(it, k[2], k[3]) }
check "off: 'Kill' goes straight on in all #{want.size} places", want.size > 250 && want.values.none?(&:nil?)
set(KillConfirm, true)
bad = []; asked = 0
want.each do |k, to|
  w, it = ask.call(*k); texts = $game_message.choices.dup; w.select(at.call); press.call(w, :C)
  if win(w, :@killconfirm).nil?
    bad << [k[0, 2], :lost] unless done.call(it, k[2], k[3]) == to
    next
  end
  asked += 1
  bad << [k[0, 2], :early] if done.call(it, k[2], k[3])
  bad << [k[0, 2], :cursor] unless $game_message.choices == ["No", "Yes, kill"] && w.index == 0
  press.call(w, :C); bad << [k[0, 2], :no] unless $game_message.choices == texts && done.call(it, k[2], k[3]).nil? && w.active && w.index == at.call
  press.call(w, :C); press.call(w, :B); bad << [k[0, 2], :esc] unless $game_message.choices == texts && done.call(it, k[2], k[3]).nil? && win(w, :@killconfirm).nil?
  press.call(w, :C); press.call(w, :DOWN); press.call(w, :C); bad << [k[0, 2], :yes, to, done.call(it, k[2], k[3])] unless done.call(it, k[2], k[3]) == to
end
check "on: asks in #{asked}, 'No' and Esc go back, 'Yes' leads where it did#{bad.empty? ? '' : ": #{bad.size} #{bad.first(5).inspect}"}", bad.empty? && asked > 200
quiet = want.keys.reject { |k| ask.call(*k); KillConfirm.ask?($game_message.choices, at.call) }.map { |k| k[0] }.uniq.sort
check "  not where the game asks again itself: maps #{quiet.inspect}", quiet == [178] + (263..272).to_a + [280]
k = want.keys.find { |x| x[0] == 2 && x[1] > 0 }; w, = ask.call(*k); n = (0...w.item_max).find { |x| x != at.call }; w.select(n); press.call(w, :C)
check "  other choices aren't asked about", win(w, :@killconfirm).nil?
set(NoHScenes, true); w, it = ask.call(*k); w.select(at.call); press.call(w, :C); press.call(w, :DOWN); press.call(w, :C)
check "  with No H-Scenes too", done.call(it, k[2], k[3]) == want[k]; set(NoHScenes, false)
$game_message.clear
finish
