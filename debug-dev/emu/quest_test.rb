# Quest Tracker: what it says against the game's own events: covenants and
# their prices, where the tales come from, the talks at 0 SEN, and that what
# a warning warns about really happens.
require_relative '../config'
ARGV.replace([Cfg.mod('QuestTracker')]) if ARGV.empty?
require_relative 'harness'
Q = QuestTracker
S = $game_switches; V = $game_variables
def reset(sw = [], vars = {})
  (1..1100).each { |i| S[i] = false }; [8, 9, 10, 11, 36, 46, 58, 67, 88].each { |i| V[i] = 0 }; Q::COVENANTS.each { |c| V[c.level] = 0 }
  V[38] = 100; $game_self_switches.instance_variable_set(:@data, {})
  sw.each { |i| S[i] = true }; vars.each { |k, v| V[k] = v }
end
def state(n); Q.covenant_state(Q.covenant(n)); end
def warned(id); r = Q.warnings.find { |w, _| w.id == id }; r && (r[1] ? :now : :later); end
def rest; play_event($data_common_events[34].list, 0); end   # what the game does with the story at a bonfire
def pages(map, id); load_data(sprintf('Data/Map%03d.rvdata2', map)).events[id].pages; end

# Covenants: pay for all three levels with the game's own events.
CE = { "Node" => 80, "Lizard Bill" => 81, "Dodo" => 82, "Shisha" => 83, "The Duchess" => 84, "Queen Lorina" => 85, "Hatta the Hatter" => 86, "Mock Turtle" => 87,
       "Victoria" => 88, "Bandersnatch" => 89, "Jubjub" => 90, "Jabberwock" => 91, "Wolris" => 92, "Kuti" => 93, "Dum and Dee" => 94, "Prickett" => 95, "Sho" => 351 }
check "all #{CE.size} covenants are listed", Q::COVENANTS.map(&:name).sort == CE.keys.sort
bad = Q::COVENANTS.reject do |c|
  list = $data_common_events[CE[c.name]].list
  prices = list.select { |x| x.code == 125 && x.parameters[0] == 1 && x.parameters[1] == 0 }.map { |x| x.parameters[2] }.uniq
  made = list.any? { |x| x.code == 121 && x.parameters == [c.made, c.made, 0] }
  (c.costs - prices).empty? && made && list.any? { |x| x.code == 122 && x.parameters[0] == c.level }
end
check "their switches, levels and prices are the game's#{bad.empty? ? '' : ": #{bad.map(&:name).inspect}"}", bad.empty?
reset; $game_party.gain_gold(50_000)
a = state("Node"); play_event($data_common_events[80].list, 0); b = state("Node"); before = $game_party.gold
play_event($data_common_events[80].list, 0, 0); line = Q.rows(:covenants)[0]
check "Node, with the game's event: #{line[1]}, #{line[3]}", a == :open && b == :made && V[68] == 1 && before - $game_party.gold == 1_000 && line[1] == "Level 1" && line[3] == "Level 2 costs 3,000 souls."
reset([169, 188]); a = state("Lizard Bill"); S[187] = true; check "locked up, then dead", a == :jailed && state("Lizard Bill") == :lost

# The tale list against the archive's shelves, and against where they come from.
shelf = load_data('Data/Map181.rvdata2').events
bad = Q::TALES.reject { |t| p = shelf[t.shelf].pages; p[0].list.any? { |c| c.code == 111 && c.parameters[0, 2] == [8, t.item] } && p[1].condition.self_switch_ch == "A" }
check "all #{Q::TALES.size} tales have the right shelf", bad.empty? && Q::TALES.size == 31 && Q::TALES.map(&:item).uniq.size == 31
places = Hash.new { |h, k| h[k] = [] }; summon = []
Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].each do |f|
  m = f[/\d+(?=\.)/].to_i; d = load_data(f)
  d.events.each { |_, e| e.pages.each { |p| p.list.each_with_index { |c, i|
    next unless c.code == 126 && c.parameters[1] == 0
    places[c.parameters[0]] << d.display_name
    up = p.list[0...i].reverse.find { |q| q.code == 111 && q.indent < c.indent }
    summon << c.parameters[0] if up && up.parameters[0] == 0 && $data_system.switches[up.parameters[1]] =~ /召喚\z/ } } }
end
check "the ones that need someone summoned say so", Q::TALES.select { |t| t.how.include?("Only if you call") }.map(&:item).sort == summon.uniq.select { |i| Q::TALES.any? { |t| t.item == i } }.sort
puts "        summoned help: #{summon.uniq.size} tales"
reset; t = Q::TALES[2]
a = Q.tale_state(t); S[59] = true; b = Q.tale_state(t); $game_party.gain_item($data_items[t.item], 1); c = Q.tale_state(t)
play_event(shelf[t.shelf].pages[0].list, t.shelf) { false }
$game_self_switches[[181, t.shelf, "A"]] = true
check "#{Q.tale_name(t)}: open, missed, with you, returned", [a, b, c, Q.tale_state(t)] == [:open, :missed, :carried, :shelved]

# Talks at 0 SEN: each event is where it says, counts, and ends when it says.
# (574: map 26 is flooded, and another one takes its place.)
bad = Q::TALKS.reject do |t|
  e = load_data(sprintf('Data/Map%03d.rvdata2', t.map)).events[t.event]; ps = e.pages
  var = t.name.start_with?("Alice") ? 10 : 9
  at = ps.index { |p| p.list.any? { |c| c.code == 122 && c.parameters[0] == var && c.parameters[2] == 1 } } or next false
  conds = ps[at].condition
  after = ps[at + 1..-1].map(&:condition)
  low = conds.switch1_valid && conds.switch1_id == 14
  need = t.needs.nil? || [conds.switch1_id, conds.switch2_id].include?(t.needs)
  gone = after.map { |c| c.switch1_valid ? c.switch1_id : nil }.compact
  step = after.map { |c| c.variable_valid && c.variable_id == 11 ? c.variable_value : nil }.compact[0]
  low && need && (t.gone - gone - (t.map == 26 ? [574] : [])).empty? && (gone - t.gone - [14, 178]).empty? && step == t.step && ps[at].list.any? { |c| [121, 122, 123].include?(c.code) }
end
check "all #{Q::TALKS.size} talks are the game's#{bad.empty? ? '' : ": #{bad.map(&:name).inspect}"}", bad.empty?
all = Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].map { |f| load_data(f).events.map { |i, e| e.pages.any? { |p| p.list.any? { |c| c.code == 122 && [9, 10].include?(c.parameters[0]) && c.parameters[2] == 1 } } ? [f[/\d+(?=\.)/].to_i, i] : nil }.compact }.flatten(1)
check "  and there are no others", (all - Q::TALKS.map { |t| [t.map, t.event] }).empty?
reset([14]); play_event(pages(26, 30)[0].list, 30) { false }
reset([], 11 => 2); check "Red Hood's first talk missed means all of hers are", Q::TALKS.select { |t| t.name =~ /\ARed/ }.all? { |t| Q.talk_state(t) == :missed } && Q::TALKS.select { |t| t.name =~ /\AAlice/ }.all? { |t| Q.talk_state(t) == :open }

# Warnings: warned first, then lost by the game's own event.
people = ["Lizard Bill", "Dodo", "Shisha", "The Duchess", "Dum and Dee", "Hatta the Hatter", "Mock Turtle", "Wolris"]
reset([], 11 => 5); a = warned(:jubjub); V[11] = 9; b = warned(:jubjub); V[11] = 10; rest
check "Jubjub alive at step 10: warned, then a rest loses #{people.count { |n| state(n) == :lost }} of #{people.size}", a == :later && b == :now && people.all? { |n| state(n) == :lost }
reset([459], 11 => 10); a = warned(:jubjub); rest
check "  beaten in time: no warning, nobody lost", a.nil? && people.none? { |n| state(n) == :lost } && S[501]
reset([71], 71 => 3, 67 => 4, 11 => 6); a = warned(:shisha); rest; b = state("Shisha"); V[67] = 5; rest
check "Shisha: warned at 4 smokes, dead after 5", a == :now && b == :made && state("Shisha") == :lost
reset([196], 58 => 8); a = warned(:dodo); text = Q.rows(:warnings).find { |r| r[0].start_with?("Dodo") }[3]; V[58] = 10; $game_map.setup(37)
play_event($game_map.events[53].list, 53)
check "Dodo: warned (#{text[/So far.*/]}), a beast after 10", a == :now && text.include?("So far: 8.") && state("Dodo") == :lost
reset([169, 189], 69 => 3); a = warned(:bill); $game_self_switches[[62, 84, "A"]] = $game_self_switches[[62, 84, "B"]] = true; $game_map.setup(62)
play_event($game_map.events[84].list, 84, 1)
check "Bill: warned, lost by the wrong answer", a == :now && state("Lizard Bill") == :lost
reset([213], 11 => 3); check "the Duchess: urgent once you're at her table", warned(:duchess) == :now; S[221] = true; check "  not after dinner", warned(:duchess).nil?
reset(Q::PRISONERS, 84 => 2); a = warned(:dormouse); rest; check "the Dormouse: warned, then the rampage", a == :now && S[170]
reset([568, 174, 459], 11 => 9); a = warned(:kuti); V[11] = 10; rest; check "Kuti: warned, then loose", a == :now && S[569]
reset([], 38 => 35); a = warned(:sen30); V[38] = 5; check "SEN: warned at both steps", a == :now && warned(:sen30).nil? && warned(:sen0) == :now
reset([102]); check "a new game: only what can still go wrong", Q.warnings.map { |w, now| [w.id, now] } == [[:jubjub, false]]

reset; Q.forget_alerts; $shown = []
class << QuestBanner; def show(t); $shown << t; end; end
Q.check_alerts; V[11] = 9; Q.check_alerts; Q.check_alerts
check "banner: once, when a warning turns urgent", $shown == ["! Jubjub: before the story's 10th step"]
Q.forget_alerts; Q.check_alerts
check "banner: not for what was already urgent in a loaded save", $shown.size == 1

# The flood on the Beach of Grief ends two talks and the Mock Turtle's covenant.
talk = lambda { |n| QuestTracker.talk_state(QuestTracker::TALKS.find { |t| t.name == n }) }
$game_self_switches[[26, 30, "A"]] = false; $game_switches[574] = false; $game_switches[162] = false; a = talk["Alice: Beach of Grief"]
$game_switches[574] = true; b = talk["Alice: Beach of Grief"]; $game_self_switches[[26, 30, "A"]] = true; c = talk["Alice: Beach of Grief"]
$game_switches[417] = $game_switches[424] = $game_switches[418] = false; $game_switches[162] = true
check "the flood: the talk with Alice there is missed, unless you've had it", [a, b, c] == [:open, :missed, :done]
check "  and the Mock Turtle is lost", QuestTracker.covenant_state(QuestTracker.covenant("Mock Turtle")) == :lost
finish
