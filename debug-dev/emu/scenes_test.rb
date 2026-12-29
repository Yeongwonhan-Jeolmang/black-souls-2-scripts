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
with = lists.select { |_, _, l| l.any? { |c| c.code == 117 && H::SCENES.include?(c.parameters[0]) } }
$game_party.gain_gold(9_000_000)
with.each { |m, i, l| 4.times { |a| $game_map.setup(m) if a == 0; play_event(l, i, a, 1500) } }
check "#{with.size} events with a scene, all kinds of answers: none starts", with.size > 60 && ($ran & H::SCENES).empty? && !$ran.empty?
class Game_Interpreter
  alias nohscenes_command_117 t_117
  %w[201 301 351 352 353 354].each { |c| alias_method "command_#{c}", "t_#{c}" }
end
check "not even when called directly", H::SCENES.all? { |n| H.skip?(n) } && !H.skip?(1) && !H.skip?(34)

# The scenes themselves: nothing the story needs may be set in there.
def writes(l); l.select { |c| c.code == 121 }.map { |c| (c.parameters[0]..c.parameters[1]).to_a }.flatten; end
set_in = H::SCENES.map { |n| ce = $data_common_events[n]; ce ? writes(ce.list) : [] }.flatten.uniq
reads = Hash.new { |h, k| h[k] = [] }
lists.each { |m, i, l| l.each { |c| reads[c.parameters[1]] << [m, i] if c.code == 111 && c.parameters[0] == 0 } }
Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].each { |f| load_data(f).events.each { |i, e| e.pages.each { |pg| c = pg.condition
  reads[c.switch1_id] << [f[/\d+(?=\.)/].to_i, i] if c.switch1_valid; reads[c.switch2_id] << [f[/\d+(?=\.)/].to_i, i] if c.switch2_valid } } }
used = set_in.select { |s| (reads[s].uniq - [[2, 0]]).any? { |m, _| m != 100 } && ![7, 749].include?(s) }   # 100: the gallery of scenes, 7: music, 749: a piece of Candy
check "nothing the story reads is set in a skipped scene#{': ' + used.map { |s| [s, reads[s].uniq.first(4)] }.inspect unless used.empty?}", used.empty?
H.on = false
check "off again: everything back", !$game_switches[20] && !H.skip?(H::SCENES[0]) && H.reword_all(["Kill", "Rape"]) == ["Kill", "Rape"]
finish
