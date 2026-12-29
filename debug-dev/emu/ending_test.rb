# Ending Tracker: its answers against the game's own events. Each ending is
# played to the switch the game sets for it.
require_relative '../config'
ARGV.replace([Cfg.mod('EndingTracker')]) if ARGV.empty?
require_relative 'harness'
T = EndingTracker
S = $game_switches; V = $game_variables
class Game_Interpreter
  def command_301; @branch[@indent] = $won ? 0 : 2; end     # 0 = won, 2 = lost
  def command_353; $over = true; end
  def command_354; end
end
def reset(sw = [], vars = {})
  (1..1100).each { |i| S[i] = false }; (8..11).each { |i| V[i] = 0 }; T::COVENANTS.each { |c| V[c[1]] = 0 }
  V[38] = 100; $game_self_switches.instance_variable_set(:@data, {})
  sw.each { |i| S[i] = true }; vars.each { |k, v| V[k] = v }
end
# The commands of an event, with you somewhere you can walk all ways.
def ev(map, id, page)
  $game_map.setup(map); e = load_data(sprintf('Data/Map%03d.rvdata2', map)).events[id]
  $game_player.moveto($game_map.width / 2, $game_map.height / 2)
  $game_player.instance_variable_set(:@through, true)
  e.pages[page].list
end
def rest; play_event($data_common_events[34].list, 0); end
def text(page); T.lines(page).map { |m, t| t }; end
# Runs a list up to the first switch of an ending.
def ending(list, id, answer, won = true)
  $won = won; $over = false
  play_event(list, id, answer, 200_000) { $game_player.instance_variable_set(:@transferring, false); (507..513).any? { |i| S[i] } }
  (507..513).find { |i| S[i] }
end

reset
check "a new game: everything is still open", T.endings.map { |_, pg, seen| [T.state(pg), seen] }.uniq == [[:open, false]] && T.endings.map(&:first) == ("A".."H").map { |n| "Ending #{n}" }
V[11] = 9; rest; a = [T.lines(:a)[0][0], T.lines(:a)[1][0]]
V[11] = 10; S[459] = true; rest; b = [T.lines(:a)[0][0], T.lines(:a)[1][0], T.lines(:a)[2][0]]
play_event(ev(101, 15, 0), 15)
check "10 steps, a rest, Node: then the door is open", a == [false, false] && b == [true, true, false] && S[502] && T.state(:a) == :ready && T.state(:c) == :ready
check "  D and E go by your SEN", T.state(:d) == :ready && T.state(:e) == :open && (V[38] = 0; T.state(:d) == :open && T.state(:e) == :ready)

got = {}
[[:a, 100, 0, true], [:c, 100, 0, false], [:d, 100, 1, true], [:e, 0, 1, true]].each do |page, sen, answer, won|
  reset([459, 501, 502], 11 => 10, 38 => sen, 8 => 1); S[14] = sen <= 0
  ready = T.state(page) == :ready
  got[page] = [ready, ending(ev(175, 6, 0), 6, answer, won)]
end
check "A, C, D and E, played: #{got.inspect}", got == { :a => [true, 507], :c => [true, 509], :d => [true, 510], :e => [true, 511] }

# B
reset([157], 68 => 3)
T::COVENANTS.each { |_, v, _, _| V[v] = 3 }
a = T.state(:b); rest; b = T.state(:b)
check "B: nine covenants, then a rest", a == :open && b == :ready && S[516]
V[70] = 2; S[194] = true; c = T.lines(:b).find { |m, _| m == :lost }
check "  someone dead before level 3 closes it: #{c && c[1]}", T.state(:b) == :closed && c[1] == "Dodo is lost"
V[70] = 3; check "  after level 3 it doesn't matter", T.state(:b) == :ready
S[514] = true; check "  nor after another ending in the same playthrough", T.state(:b) == :closed
node = $data_common_events[80].list
at = node.index { |x| x.code == 201 && x.parameters[1] == 191 }
up = node[0...at].select { |x| x.code == 111 }.map(&:parameters).select { |q| q[0] == 0 }.map { |q| q[1, 2] }
check "  the game asks for the same two switches", (up & [[514, 1], [516, 0]]).size == 2

# F and G
def transition(alice, red, ring)
  reset([514], 10 => alice, 9 => red); [11].each { |i| V[i] = 10 }
  $game_party.lose_item($data_armors[131], 99, true); $game_party.gain_item($data_armors[131], 1) if ring
  before = T.lines(:f).first(4).all? { |m, _| m == true }
  play_event($data_common_events[201].list, 0) { $game_player.instance_variable_set(:@transferring, false); false }
  [before, S[517]]
end
r = [[6, 10, true], [5, 10, true], [6, 9, true], [6, 10, false], [6, 14, true]].map { |a, b, c| transition(a, b, c) }
check "the hidden route opens exactly when it says#{r.all? { |x, y| x == y } ? '' : ": #{r.inspect}"}", r.all? { |x, y| x == y } && r.map(&:last) == [true, false, false, false, true]
transition(6, 10, true); check "  and after New Game Plus: ready", T.state(:f) == :ready && T.state(:g) == :ready
S[518] = true; check "  on it, A to E are closed", [:a, :c, :d, :e].all? { |x| T.state(x) == :closed } && T.state(:f) == :open && T.state(:g) == :open
$won = true; play_event(ev(194, 8, 0), 8, 0, 100_000); a = [T.state(:f), T.state(:g)]
check "  standing with Mary Ann closes G", S[519] && a == [:open, :closed]
check "  and ends in F", ending(ev(179, 3, 0), 3, 0) == 512
S[519] = false; S[512] = false; play_event(ev(194, 8, 0), 8, 1, 100_000); check "  with Red Hood it's the other way round", S[520] && T.state(:f) == :closed && T.state(:g) == :open
check "  and G comes at the end of the way out", ending(ev(187, 6, 0), 6, 0) == 513
play_event(ev(121, 1, 0), 1, 0, 100_000) { $game_player.instance_variable_set(:@transferring, false); false }
check "G is remembered", S[524] && T.endings[6][2] == true && T.lines(:h)[0][0] == true

# H: each step by its own event
reset([524]); steps = [[653, 202, 10], [866, 304, 3], [888, 329, 112], [943, 351, 9], [994, 378, 1], [996, 361, 6], [1050, 374, 74]]
right = steps.each_with_index.all? do |(s, m, e), i|
  sets = load_data(sprintf('Data/Map%03d.rvdata2', m)).events[e].pages.any? { |p| p.list.any? { |c| c.code == 121 && s.between?(c.parameters[0], c.parameters[1]) && c.parameters[2] == 0 } }
  was = T.lines(:h)[i + 1][0]; S[s] = true
  sets && !was && T.lines(:h)[i + 1][0]
end
check "H: every step is ticked by the game's own event", right && T.state(:h) == :ready

reset([574], 10 => 5); a = T.state(:g); $game_self_switches[[26, 30, "A"]] = true; b = T.state(:g)
check "the flood closes F and G if you haven't talked to Alice on the beach", a == :closed && b == :open
finish
