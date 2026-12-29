# No H-Scenes: every choice in the game, every scene call, and the choices
# that move the story on.
require_relative '../config'
ARGV.replace([Cfg.mod('NoHScenes')]) if ARGV.empty?
require_relative 'harness'
class << NoHScenes; attr_accessor :on, :rape, :others; def opt(n); n == :ENABLED ? @on : n == :RAPE_CHOICE ? (@rape || :hide) : @others != false; end; end
H = NoHScenes
raw = lambda { |i| $game_switches.instance_variable_get(:@data)[i] }
$game_switches[20] = false; H.on = false
check "off: the game's own setting decides", !$game_switches[20] && ($game_switches[20] = true; $game_switches[20])
$game_switches[20] = false; H.on = true
check "on: reads as skipped, but the save isn't changed", $game_switches[20] && !raw[20]

lists = Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].sort.map { |f| m = f[/\d+(?=\.)/].to_i
  m == 29 ? [] : load_data(f).events.map { |i, e| e.pages.map { |pg| [m, i, pg.list] } }.flatten(1) }.flatten(1)
lists += $data_common_events.compact.map { |c| [2, 0, c.list] }
CHOICES = []
lists.each { |m, i, l| l.each_with_index { |c, j| CHOICES << [m, i, l, j] if c.code == 102 } }

# Shows a choice the way the game does: [the interpreter, the texts, the
# branch each one and Esc lead to]
def ask(c)
  m, i, l, j = c
  $game_map.instance_variable_set(:@map_id, m); $game_message.clear
  it = Game_Interpreter.new
  { :@map_id => m, :@event_id => i, :@list => l, :@index => j, :@indent => l[j].indent, :@branch => {} }.each { |k, v| it.instance_variable_set(k, v) }
  it.setup_choices(Marshal.load(Marshal.dump(l[j].parameters)))
  msg = $game_message; n = msg.choices.size
  to = (0..n).map { |x| msg.choice_proc.call(x); it.instance_variable_get(:@branch)[l[j].indent] }
  it.instance_variable_get(:@branch).clear
  [it, msg.choices.dup, to, msg.choice_cancel_type]
end
bad = []; hidden = 0; reworded = Hash.new(0); only_kill = 0
CHOICES.each do |c|
  H.on = false; _, t0, to0, esc0 = ask(c)
  H.on = true;  _, t1, to1, esc1 = ask(c)
  next if t0.empty?
  bad << [c[0, 2], "nothing left"] if t1.empty?
  hidden += t0.size - t1.size
  t1.each_with_index { |t, n| at = to0[0...-1].index(to1[n]); bad << [c[0, 2], "wrong branch"] unless at; reworded[t] += 1 if at && !t0.include?(t) }
  only_kill += 1 if t1.map { |t| H.plain(t) }.uniq == ["Kill"] && t0.size > 1
  bad << [c[0, 2], "Esc"] unless esc1 == esc0 || esc1 == 0
  gone = t0.reject { |t| t1.include?(t) }.map { |t| H.plain(t) }
  bad << [c[0, 2], gone] unless (gone - H::RAPE - H::HIDDEN - H::STAY - [H::LOVE]).empty?
end
$game_message.clear
check "#{CHOICES.size} choices: #{hidden} options removed, the rest lead where they did#{bad.empty? ? '' : ": #{bad.size} #{bad.first(5).inspect}"}", bad.empty? && hidden > 90
check "  never left with only \"Kill\"", only_kill == 0
puts "        under another name: #{reworded.inspect}"

# The "Rape" choice: hidden or greyed out, in the game's own choice window.
require_relative 'real_keys'
H.on = false
mine = CHOICES.select { |c| ask(c)[1].any? { |t| H::RAPE.include?(H.plain(t)) } }
H.on = true
class Cw < Window_ChoiceList; def initialize; super(Struct.new(:y, :height).new(360, 120)); end; end
shown = lambda { |c| it, = ask(c); w = Cw.new; w.start; w.openness = 255; [w, it] }
where = lambda { $game_message.choices.index { |t| H::RAPE.include?(H.plain(t)) } }
enter = lambda { |w, n| w.instance_variable_set(:@index, n); w.activate; $HELD = []; Input.update; $HELD = [:C]; Input.update; w.update; $HELD = []; Input.update }
branch = lambda { |it, c| it.instance_variable_get(:@branch)[c[2][c[3]].indent] }
[true, false].each do |others|
  H.others = others; H.rape = :hide
  check "'Rape' hidden in all #{mine.size} places#{' (other choices kept)' unless others}", mine.size > 20 && mine.all? { |c| shown.call(c); $game_message.choices.size > 0 && where.call.nil? }
  H.rape = :grey
  wrong = mine.reject do |c|
    w, it = shown.call(c); at = where.call; next false unless at
    enter.call(w, at); stuck = branch.call(it, c).nil? && !w.command_enabled?(at)
    n = (0...w.item_max).find { |x| x != at && w.command_enabled?(x) }
    next stuck unless n
    enter.call(w, n); stuck && !branch.call(it, c).nil?
  end
  check "  greyed out: there, Enter does nothing on it, the others work#{': ' + wrong.first(3).map { |c| c[0, 2] }.inspect unless wrong.empty?}", wrong.empty?
  H.rape = :off
  same = mine.all? { |c| w, it = shown.call(c); at = where.call; next false unless at && w.command_enabled?(at); enter.call(w, at); !branch.call(it, c).nil? && H.skip?(H::SCENES[0]) }
  check "  off: there and works as in the game, scenes still skipped", same
end
H.on = false; H.others = true; H.rape = :grey; w, = shown.call(mine[0]); check "  mod off: nothing is greyed out", w.command_enabled?(where.call)
H.on = true; H.rape = :hide; $game_message.clear

# Nothing that starts a scene.
class Game_Interpreter
  alias t_117 nohscenes_command_117
  def nohscenes_command_117; ($ran ||= []) << @params[0]; end
  %w[201 301 351 352 353 354].each { |c| alias_method "t_#{c}", "command_#{c}"; define_method("command_#{c}") { @branch[@indent] = 0 } }
end
srand 4; $ran = []
with = lists.select { |m, _, l| m != 100 && l.any? { |c| c.code == 117 && H::SCENES.include?(c.parameters[0]) } }
$game_party.gain_gold(9_000_000)
with.each { |m, i, l| 4.times { |a| $game_map.setup(m) if a == 0; play_event(l, i, a, 1500) } }
check "#{with.size} events with a scene, all kinds of answers: none starts", with.size > 60 && ($ran & H::SCENES).empty? && !$ran.empty?
class Game_Interpreter
  alias nohscenes_command_117 t_117
  %w[201 301 351 352 353 354].each { |c| alias_method "command_#{c}", "t_#{c}" }
end
check "not even when called directly", H::SCENES.all? { |n| H.skip?(n) } && !H.skip?(1) && !H.skip?(34)

# The Room of Reminiscence: skipped scenes are unlocked in there all the same.
room  = load_data('Data/Map100.rvdata2').events
plays = {}   # switch => the event in the room, the scene
room.each { |i, e| e.pages.each { |pg| c = pg.list.find { |x| x.code == 117 }; plays[pg.condition.switch1_id] ||= [i, c.parameters[0]] if c } }
check "every scene has its place in the room (#{plays.size})", plays.keys.sort == H.records.values.uniq.sort && plays.all? { |s, (_, n)| H.records[n] == s }
lock  = lambda { plays.each_key { |s| $game_switches[s] = false } }
got   = lambda { plays.keys.select { |s| raw[s] } }
call  = lambda { |n| it = Game_Interpreter.new; { :@params => [n], :@indent => 0, :@branch => {}, :@list => [], :@index => 0 }.each { |k, v| it.instance_variable_set(k, v) }; it.command_117 }
$game_map.setup(2); H.on = true
wrong = H::SCENES.reject { |n| lock[]; call[n]; H.records[n].nil? || raw[H.records[n]] }
check "a scene that's skipped is unlocked, all #{H::SCENES.size}#{': ' + wrong.inspect unless wrong.empty?}", wrong.empty?

# Choices that aren't there: what they unlock against really picking them,
# with the mod off and the game's own setting on, giving random answers.
class Game_Interpreter
  %w[201 301 351 352 353 354].each { |c| define_method("command_#{c}") { @branch[@indent] = 0 } }
end
srand 12; missed = []; extra = []; total = 0; all = {}; tried = 0
CHOICES.each do |c|
  next if c[0] == 100
  tried += 1
  3.times do |round|
    $game_map.setup(c[0]) if round == 0
    lock[]
    (100..700).each { |i| $game_switches[i] = round > 0 && rand < 0.3 }
    (60..110).each { |i| $game_variables[i] = round == 0 ? 0 : rand(5) }
    $game_party.gain_gold(9_000_000)
    H.on = false; _, t0, to0, = ask(c); on = $game_message.choice_enables.dup; H.on = true
    lock[]; before = $game_switches.instance_variable_get(:@data).dup; vars = $game_variables.instance_variable_get(:@data).dup; selfs = $game_self_switches.instance_variable_get(:@data).dup
    ask(c); mine = got[]; $game_message.clear
    mine.each { |s| all[s] = 1 }
    gone = (0...t0.size).select { |i| on[i] != false && H.reword(t0[i], c[2]).nil? }
    total += gone.size if round == 0
    extra << [c[0, 2], mine] if gone.empty? && !mine.empty?
    H.on = false
    gone.each do |i|
      2.times do
        [[$game_switches, before], [$game_variables, vars], [$game_self_switches, selfs]].each { |o, d| o.instance_variable_set(:@data, d.dup) }
        $game_switches[20] = true
        m, id, l, j = c; at = j; n = to0[i]
        (n / 5).times { at = (at + 1...l.size).find { |x| l[x].indent == l[at].indent && l[x].code == 404 } + 1 }
        from = (at + 1...l.size).find { |x| l[x].indent == l[at].indent && l[x].code == 402 && l[x].parameters[0] == n % 5 }
        to   = (from + 1...l.size).find { |x| l[x].indent <= l[from].indent }
        part = l[from + 1...to].map { |x| y = x.dup; y.indent -= l[from].indent + 1; y } + [RPG::EventCommand.new]
        play_event(part, id, rand(4), 800)
        missed << [c[0, 2], got[] - mine] unless (got[] - mine).empty?
      end
    end
    H.on = true
    [[$game_switches, before], [$game_variables, vars], [$game_self_switches, selfs]].each { |o, d| o.instance_variable_set(:@data, d.dup) }
  end
end
check "#{total} removed choices unlock what picking them would#{missed.empty? ? '' : ": #{missed.uniq.size} missed #{missed.uniq.first(6).inspect}"}", missed.empty? && total > 200
check "  and a list with nothing removed unlocks nothing#{': ' + extra.first(3).inspect unless extra.empty?}", extra.empty?
# The rest: in events that go on without asking, or behind a choice that's there.
H.on = true
(plays.keys - all.keys).each do |s|
  spots = lists.select { |m, _, l| m != 100 && l.any? { |c| (c.code == 117 && H.records[c.parameters[0]] == s) || (c.code == 121 && c.parameters[0, 3] == [s, s, 0]) } }
  spots.each do |m, i, l|
    next if l.equal?($data_common_events[plays[s][1]].list)
    8.times { |a| break if all[s]; $game_map.setup(m) if a == 0; lock[]; play_event(l, i, a < 4 ? a : rand(4), 3000); all[s] = 2 if raw[s] }
  end
end
# What's left needs a certain point in the story: there the game has to unlock
# it by itself, and not behind a choice that's gone.
(plays.keys - all.keys).each do |s|
  lists.each do |m, _, l|
    $game_map.instance_variable_set(:@map_id, m)
    l.each_with_index do |c, i|
      next unless m != 100 && c.code == 121 && c.parameters[0, 3] == [s, s, 0]
      above = []; deep = c.indent
      (i - 1).downto(0) { |k| (above << l[k]; deep = l[k].indent) if l[k].indent < deep }
      all[s] = 3 if above[0] && above[0].code == 111 && above[0].parameters[0, 3] == [0, 20, 0] && above.none? { |x| x.code == 402 && H.reword(x.parameters[1], l).nil? }
    end
  end
end
never = plays.keys - all.keys
check "every scene can be unlocked by playing: #{all.values.count(1)} by removed choices, #{all.values.count(2)} in other events, #{all.values.count(3)} by the story#{", not: " + never.map { |s| [s, plays[s]] }.inspect unless never.empty?}", never.empty?

# In the room itself: all of it plays, and its own setting works.
class Game_Interpreter; alias t2_117 nohscenes_command_117; def nohscenes_command_117; ($ran ||= []) << @params[0]; end; end
lock[]; $game_switches[20] = false; $game_map.setup(100); plays.each_key { |s| $game_switches[s] = true }; $ran = []
$game_map.refresh
plays.each_value { |i, _| play_event($game_map.events[i].list, i, 0, 500) }
silent = plays.values.map(&:last) - $ran
check "in the room every scene can be played#{': not ' + silent.inspect unless silent.empty?}", silent.empty?
ask([100, plays.values[0][0], $game_map.events[plays.values[0][0]].list, $game_map.events[plays.values[0][0]].list.index { |x| x.code == 102 }])
was = $game_switches[20]; $game_switches[20] = true; now = $game_switches[20]; $game_switches[20] = false
check "  its own setting shows what's really set", was == false && now == true
$game_map.setup(2); check "  outside, scenes are skipped again", $game_switches[20] == true && H.skip?(H::SCENES[0])
class Game_Interpreter; alias nohscenes_command_117 t2_117; %w[201 301 351 352 353 354].each { |c| alias_method "command_#{c}", "t_#{c}" }; end
lock[]; $game_message.clear

# The scenes themselves: nothing the story needs may be set in there.
def writes(l); l.select { |c| c.code == 121 }.map { |c| (c.parameters[0]..c.parameters[1]).to_a }.flatten; end
set_in = H::SCENES.map { |n| ce = $data_common_events[n]; ce ? writes(ce.list) : [] }.flatten.uniq
reads = Hash.new { |h, k| h[k] = [] }
lists.each { |m, i, l| l.each { |c| reads[c.parameters[1]] << [m, i] if c.code == 111 && c.parameters[0] == 0 } }
Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].each { |f| load_data(f).events.each { |i, e| e.pages.each { |pg| c = pg.condition
  reads[c.switch1_id] << [f[/\d+(?=\.)/].to_i, i] if c.switch1_valid; reads[c.switch2_id] << [f[/\d+(?=\.)/].to_i, i] if c.switch2_valid } } }
used = set_in.select { |s| (reads[s].uniq - [[2, 0]]).any? { |m, _| m != 100 } && s != 7 && !plays.key?(s) }   # 100: the room, 7: music
check "nothing the story reads is set in a skipped scene#{': ' + used.map { |s| [s, reads[s].uniq.first(4)] }.inspect unless used.empty?}", used.empty?
H.on = false
check "off again: everything back", !$game_switches[20] && !H.skip?(H::SCENES[0]) && H.reword_all(["Kill", "Rape"]) == ["Kill", "Rape"]
finish
