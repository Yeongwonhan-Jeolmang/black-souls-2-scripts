# Covenant Guard, SEN Lens, Chaos Dungeon Helper, Mansion Clock and Route
# Finder's tales, with the game's own events.
require_relative 'harness'
require_relative 'real_keys'
require_relative 'talk'
class Scene_MenuBase; def create_background; end; def dispose_background; end; end
def win(s, n); s.instance_variable_get(n); end
def texts(w); w.contents.ops.select { |o| o[0] == 'text' }.map { |o| o[5].to_s }.reject { |t| t.strip.empty? }; end
[NoHScenes, KillConfirm, NoSenLoss].each { |m| set(m, false) }
$n = 0
def map(id); load_data(File.join(Cfg::DATA_COPY, 'Map%03d.rvdata2' % id)); end
MAPS = Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].map { |f| f[/\d+(?=\.)/].to_i }.sort - [29, 100]

puts "== Covenant Guard"
C = CovenantGuard
class Cw < Window_ChoiceList; def initialize; super(Struct.new(:y, :height) { def on_show_fast; end }.new(360, 120)); end; end
ask = lambda do |m, i, l, n|
  $game_map.instance_variable_set(:@map_id, m); $game_message.clear
  it = Game_Interpreter.new; { :@map_id => m, :@event_id => i, :@list => l, :@index => n, :@indent => l[n].indent, :@branch => {} }.each { |k, v| it.instance_variable_set(k, v) }
  it.setup_choices(Marshal.load(Marshal.dump(l[n].parameters))); w = Cw.new; w.start; w.openness = 255; [w, it]
end
press = lambda { |w, k| $HELD = []; Input.update; $HELD = [k]; Input.update; w.update; $HELD = []; Input.update }
all = MAPS.map { |m| map(m).events.map { |i, e| e.pages.map { |p| p.list.each_index.select { |n| p.list[n].code == 102 }.map { |n| [m, i, p.list, n] } } } }.flatten(3)
fresh(2); check "no covenants: never asks", all.first(3000).none? { |k| ask.call(*k); !(C.instance_variable_get(:@breaks) || {}).empty? }
found = {}
C::COVENANTS.each do |c|
  fresh(2); sw(c.made); var(c.level, 2); var(11, 6); var(38, 100)
  found[c.name] = all.map { |k| ask.call(*k); b = C.instance_variable_get(:@breaks).select { |_, l| l.include?(c) }.keys; [k, b] unless b.empty? }.compact
end
puts found.map { |n, l| "   #{n}: #{l.size} (#{l.map(&:last).flatten.uniq.first(5).join(', ')})" }
check "it finds a choice that breaks every covenant#{': not ' + found.select { |_, l| l.empty? }.keys.inspect if found.any? { |_, l| l.empty? }}", found.count { |_, l| l.empty? } <= 2
c = C::COVENANTS[0]; k, b = found["Node"][0]
fresh(2); sw(c.made); var(c.level, 2); w, it = ask.call(*k); at = $game_message.choices.index { |t| C.ask?(t) }; before = $game_message.choices.dup; w.select(at)
done = lambda { win(it, :@branch)[k[2][k[3]].indent] }
press.call(w, :C); title = texts(win(w, :@covenantguard_title))
check "asks first: #{title.inspect}", title == ["This breaks your covenant with", "Node. You'd lose level 2."] && $game_message.choices[0] == "No" && done.call.nil? && w.index == 0
press.call(w, :C); check "  'No' goes back", $game_message.choices == before && done.call.nil? && w.index == at
press.call(w, :C); press.call(w, :B); check "  so does Esc", $game_message.choices == before && done.call.nil?
set(KillConfirm, true); press.call(w, :C); press.call(w, :DOWN); press.call(w, :C); check "  'Yes' goes on, and Kill Confirm doesn't ask again", !done.call.nil?; set(KillConfirm, false)
set(C, false); w, it = ask.call(*k); w.select(at); press.call(w, :C); check "  off: no question", !done.call.nil?; set(C, true)
$game_message.clear

puts "== Chaos Dungeon Helper"
D = DungeonHelper
DEPTHS = [0, 1, 5, 9, 12]
roll = lambda { |depth, floor, how| set(D, how, :DEPTH); fresh(207); sw(860); var(117, depth); var(60, depth); var(119, floor); 40.times.count { var(117, depth); var(60, depth); play_event($data_common_events[283].list, 0, 0, 200) { false }; $game_message.clear; $game_variables[117] == depth + 1 } }
srand 2; wrong = []
DEPTHS.each do |d|
  from, odds = (var(117, d); var(60, d); sw(860); D.rise)
  [[:normal, 1], [:never, 0], [:always, 40]].each { |how, want| n = roll[d, from, how]; ok = how == :normal ? n > 0 && n < 25 : n == want; wrong << [d, from, odds, how, n] unless ok || (d == 12 && how == :normal); low = roll[d, from - 1, how]; wrong << [d, from - 1, how, low] unless low == 0 }
end
check "the depth rises where it says: sometimes, never, always; not a floor before #{wrong.inspect unless wrong.empty?}", wrong.empty?
set(D, :normal, :DEPTH); fresh(207); check "outside a run: no box", !D.on?
sw(675); var(119, 8); check "floor 8: #{D.rise_line[0]}", D.rise_line == ["Can get harder from floor 10 on.", false]
var(119, 9); check "floor 9: #{D.rise_line[0]}", D.rise_line == ["The next floor can be harder: 1 in 5.", true]
[673, 674].each { |i| sw(i) }; $game_map.refresh; $game_player.moveto(5, 5); puts D.lines.map { |l| "     " + l[0] }
check "  the merchant and the book, and the way to the lever", D.lines[2][0] == "Here: strange book, merchant" || D.lines[2][0] == "Here: merchant, strange book" and D.lines[3][0].start_with?("Lever:")
(665..670).each { |i| sw(i) }; $game_map.refresh; a = D.chests; ChestFinder; c = ChestMarks.new; c.update; quiet = c.instance_variable_get(:@counter).nil?; sw(781); sw(784); $game_map.refresh
check "  chests left: #{a}, after opening two #{D.chests}; Chest Finder's own counter is gone", a == 6 && D.chests == 4 && quiet && D.lines.any? { |t, _| t == "4 chests left" }
sw(664); sw(677); $game_map.refresh; check "  lever pulled: #{D.way}", D.way.start_with?("Boss door:")
floors = MAPS.select { |m| m.between?(203, 306) && map(m).events.values.any? { |e| e.pages.any? { |p| p.list.any? { |c| c.code == 117 && c.parameters == [277] } } } }
no = floors.reject { |m| fresh(m); a = D.goal; sw(664); $game_map.refresh; b = D.goal; a && a[0] == "Lever" && b && b[0] == "Door" && a[1] != b[1] }
check "  found on all #{floors.size} floors with a lever #{no.inspect unless no.empty?}", no.empty? && floors.size > 50

puts "== Mansion Clock"
M = MansionClock
house = lambda { |day, night, place| fresh(380); sw(947); sw(night ? 957 : 956); sw(place); var(892, day); var(893, 0) }
house[1, false, 948]; check "#{M.lines.inspect}", M.on? && M.lines[0] == "Day 1, daytime: 12 steps until night" && M.fresh.size >= 3
step = lambda { sw(958); it = Game_Interpreter.new; it.setup($data_common_events[354].list, 0); 3000.times { it.update; $game_message.choice_proc.call(0) if $game_message.choice?; $game_message.clear; $game_player.perform_transfer if $game_player.transfer?; break unless it.running? } }
size = M.seen.size; step.call; check "Inspect: #{M.time_line}, #{M.seen.size - size} texts read", M.left == 11 && M.seen.size > size
check "  nothing new left there, but in other rooms: #{M.fresh.inspect}", !M.new_in?(948) || M.seen.size < size + 1 && !M.fresh.empty?
var(893, 11); step.call; check "the 12th step: #{M.time_line}", $game_switches[957] && M.time_line == "Day 1, night: 12 steps until morning"
bad = []; [1, 2, 3].each { |d| [false, true].each { |n| house[d, n, 948]; M::ROOMS.each_key { |r| M::EVENTS.each { |e| w = M::Walk.new(e, r); w.run($data_common_events[e].list, 0, -1); w.texts.each { |t| M.seen[t] = true } } }; bad << [d, n] unless M.fresh.empty? } }
check "once everything is read, nothing is new, on every day and night", bad.empty?
sw(981); check "gone when the story there ends", !M.on?

puts "== SEN Lens"
L = SenLens; other = []; n = 0; unnamed = Hash.new(0)
t = Time.now
MAPS.reject { |m| m.between?(203, 306) }.each do |m|
  fresh(m); var(38, 100); $game_map.refresh
  all_of = lambda { [(1..1100).map { |i| $game_switches[i] }, (1..900).map { |i| $game_variables[i] }] }; keep = all_of.call
  rows = L.rows; other << [m, :changed] if all_of.call != keep
  n += rows.size; rows.each { |r| unnamed[r.name] += r.count if r.name =~ /Something|Corpse/; other << [m, r.name] if r.name =~ /[^\x20-\x7E]/ }
  # What it says is what the game shows once your SEN really is that.
  L::LEVELS.each_with_index do |sen, c|
    Game_Interpreter.new.operate_variable(38, 0, sen); $game_map.refresh
    $game_map.events.each_value { |e| r = L.at(sen) { e.find_proper_page }; other << [m, e.id, sen] unless r.equal?(e.instance_variable_get(:@page)) || (r.nil? && e.instance_variable_get(:@page).nil?) }
  end
end
puts "   #{n} rows, #{((Time.now - t) * 1000 / MAPS.size).round} ms a map, #{unnamed.inspect}"
check "every map: the same pages as with that SEN, nothing changed, English names #{other.first(5).inspect unless other.empty?}", other.empty? && n > 120
fresh(12); var(38, 100); $game_map.refresh; L.rows.first(8).each { |r| puts "     #{r.name} x#{r.count}: #{r.states.inspect}" }
fresh(37); L.rows.first(8).each { |r| puts "     #{r.name} x#{r.count}: #{r.states.inspect}" }

puts "== Tales in Route Finder"
R = RouteFinder
bad = (0...31).reject { |i| g = R.goal([:tale, i]); g[0] == :b ? g[1] : g[0] == :zone ? R::ZONES.any? { |z, _| z == g[1] } : g[0] == :spot }
check "all 31 lead somewhere #{bad.inspect unless bad.empty?}", bad.empty? && R::TALES.size == 31
same = (0...31).all? { |i| a, b = R::TALES[i], QuestTracker::TALES[i]; a.item == b.item && a.shelf == b.shelf && a.gone == b.gone }
check "the same tales as the Quest Tracker's", same
srand 5; bad = 300.times.reject { fresh(2); 30.times { sw(rand(999) + 1) }; (0...31).all? { |i| R.tale_state(i) == QuestTracker.tale_state(QuestTracker::TALES[i]) } }; check "  and the same state in 300 saves", bad.empty?
fresh(2, 24, 57); R.origin = [2, 24, 57]; R::BONFIRES.each { |b| sw(b[4]) if b[4] }; t = Time.now; l = R.tales; ms = ((Time.now - t) * 1000).round
check "the list, nearest first (#{ms} ms): #{l.first(3).map { |x| R.target_name(x) }.inspect}", l.size == 31 && l.map { |x| k, p = R.route(x); [{ :here => 0, :open => 1, :closed => 2, :none => 3 }[k], p ? p.size : 0] }.each_cons(2).all? { |a, b| (a <=> b) <= 0 }
i = R::TALES.index { |x| x.item == 214 }; R.guide = [:tale, i]; g = RouteGuide.new; g.update
$game_player.moveto(50, 46); 40.times { g.update }; check "leads to where it lies: #{win(g, :@text)}", win(g, :@text) == "The Little Match Girl: on this map" && win(g, :@spot) == [58, 46]
$game_party.gain_item($data_items[214], 1); 40.times { g.update }; check "once you have it: #{win(g, :@text)}", win(g, :@text).start_with?("Return The Little Match Girl") && R.guide
$game_map.setup(181); $game_player.moveto(16, 13); 40.times { g.update }; check "  in the Archive: #{win(g, :@text)}", win(g, :@text).include?("on this map")
$game_map.refresh; it = Game_Interpreter.new; it.setup($game_map.events[32].list, 32); 900.times { it.update; $game_message.choice_proc.call(0) if $game_message.choice?; $game_message.clear }; dream = item(80); 20.times { g.update }
check "  on its shelf: #{win(g, :@text)}, and you got the Dream Soul", R.guide.nil? && win(g, :@text) == "Returned: 1 of 31 tales" && dream == 1
finish
