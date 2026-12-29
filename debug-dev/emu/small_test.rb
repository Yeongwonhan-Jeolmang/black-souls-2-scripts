# Enemy HP Display, Infinite Items and Message Backlog.
require_relative '../config'
ARGV.replace(%w[EnemyHPDisplay InfiniteItems MessageBacklog].map { |m| Cfg.mod(m) }) if ARGV.empty?
require_relative 'harness'
puts "Enemy HP Display"
H = EnemyHPDisplay
class << H; attr_accessor :on, :fmt; def opt(n); n == :ENABLED ? @on : @fmt; end; end
H.on = true; H.fmt = :current_max
Spot = Struct.new(:x, :y, :height, :battler)
bad = []; formats = Hash.new(0); over = []
[0, 9].each do |stage|
  $game_variables[60] = stage
  $data_troops.compact.each do |t|
    next if t.members.empty?
    $game_troop.setup(t.id)
    spots = $game_troop.members.map { |e| Spot.new(e.screen_x, e.screen_y, 100, e) }
    st = Sprite_EnemyStatus.new(nil, spots); st.draw_status
    texts = st.bitmap.ops.select { |o| o[0] == 'text' }
    shown = $game_troop.members.select { |e| e.exist? && !e.dead? && e.enemy.note !~ /<HIDE_HP>/ }
    bad << [t.id, "count"] if texts.size != shown.size
    texts.each { |o| bad << [t.id, o[5]] if o[11] > o[3]; formats[o[5].include?('/') ? :full : o[5].include?('%') ? :percent : :short] += 1 }
    bars = st.bitmap.ops.select { |o| o[0] == 'fill' && o[3] == 80 }.map { |o| o[1, 4] }
    bars.combination(2) { |a, b| over << t.id if a[0] < b[0] + b[2] && b[0] < a[0] + a[2] && a[1] < b[1] + b[3] && b[1] < a[1] + a[3] }
  end
end
$game_variables[60] = 0
check "every enemy in every fight has a number that fits its bar (#{formats.inspect})#{bad.empty? ? '' : ": #{bad.first(4).inspect}"}", bad.empty?
$old = 0
check "bars overlap only where the game stacks enemies (#{over.uniq.size} fights)", over.uniq.size < 60
$game_troop.setup(3); e = $game_troop.members[0]
e.hp = 1
check "styles", H.text(e.hp, e.mhp, :current_max) == "1/#{e.mhp}" && H.text(1, 5000, :percent) == "1%" && H.text(0, 5000, :percent) == "0%"
H.on = false
st = Sprite_EnemyStatus.new(nil, [Spot.new(300, 280, 100, e)]); st.draw_status
check "off: the game's own bar, no text", st.bitmap.ops.none? { |o| o[0] == 'text' } && st.bitmap.ops.any? { |o| o[0] == 'grad' && o[4] == 4 }

puts "Infinite Items"
I = InfiniteItems
class << I; attr_accessor :on, :all; def opt(n); n == :ENABLED ? @on : @all; end; end
use = lambda { |id| it = $data_items[id]; $game_party.lose_item(it, 99); $game_party.gain_item(it, 2); $game_party.consume_item(it); $game_party.item_number(it) }
I.on = true; I.all = false
check "herbs, flasks, bombs and Homeward Bonedust stay", [1, 2, 3, 8, 18, 30, 34].all? { |i| use[i] == 2 }
check "souls, stat boosts and scrolls are used up", [35, 45, 65, 72, 86, 273, 316, 377].all? { |i| use[i] == 1 }
I.all = true
check "...unless you want them endless too", [35, 65, 316].all? { |i| use[i] == 2 }
$game_party.lose_item($data_items[1], 1)
check "events can still take items", $game_party.item_number($data_items[1]) == 1
I.all = false
check "story items are used up as always", [69, 70].all? { |i| use[i] == 1 }
back = lambda { |id, on| I.on = on; it = $data_items[id]; $game_party.lose_item(it, 99); $game_party.gain_item(it, 2); $game_party.consume_item(it)
  $game_map.interpreter.setup($data_common_events[it.effects.find { |e| e.code == 44 }.data_id].list); run_event; $game_party.item_number(it) }
$game_switches[675] = true      # where Homeward Bonedust doesn't work, the game gives it back
check "one that's given back isn't doubled (#{back[18, true]}, without the mod #{back[18, false]})", back[18, true] == 2 && back[18, false] == 2
$game_switches[675] = false; $game_map.interpreter.clear; I.on = true
I.on = false
check "off: used up as normal", use[1] == 1

puts "Message Backlog"
B = MessageBacklog
map_scene
$game_system.use_name_window = true
class Window_Message
  def open_and_wait; end      # no frames to wait for here
  def wait_for_one_character; end
  def input_pause; end
  def wait(n); end
end
say = lambda { |face, name, *lines|
  $game_message.clear; $game_message.face_name = face; $game_message.face_index = 0
  $game_temp.direct_show_name = name if name
  lines.each { |l| $game_message.add(l) }
  w = Window_Message.new; w.process_all_text; $game_message.clear }
say["メイベル", nil, "Hello, \\c[2]\\N[1]\\c[0].", "Second line"]
check "text without its codes, with the speaker", B.log.last[0] == :say && B.log.last[1] == "Mabel, Girl of Nihility" && B.log.last[2].size == 2 && B.log.last[2].none? { |l| l =~ /[\e\\]/ }
say["", "トカゲのビル", "I am Bill."]
check "speakers without a face are named in English", B.log.last[1] == "Lizard Bill"
say["", nil, "Nobody says this."]
check "no speaker: none is made up", B.log.last[1].nil?
say["", nil, "\u000EDJ\u000FHello"]
check "no control letters (#{B.log.last[2].inspect})", B.log.last[2][0] !~ /[\x00-\x1F]/
n = B.log.size; say["", nil, "   "]
check "empty messages aren't kept", B.log.size == n
$game_message.choices.push("Yes"); $game_message.choices.push("No"); $game_message.choice_proc = lambda { |_| }
c = Window_ChoiceList.new(Window_Message.new); c.clear_command_list; c.make_command_list; c.instance_variable_set(:@index, 1); c.call_ok_handler
check "the choice you made is kept", B.log.last[0] == :choice && B.log.last[2] == ["No"]
$game_message.clear
400.times { |i| B.add(:say, "Alice", ["Line #{i} " + "word " * (i % 30)], "alice", 0) }
check "only the last 300", B.log.size == 300 && B.log.last[2][0] =~ /\ALine 399/
check "saved with the game", Marshal.load(Marshal.dump($game_system)).instance_variable_get(:@message_backlog).size == 300
def B.opt(n); n == :SHOW_FACES ? false : const_get(n); end
w = Window_MessageBacklog.new; w.update until w.built?
wide = w.contents.ops.select { |o| o[0] == 'text' && o[11] > o[3] }
check "long lines wrap", wide.empty? && w.instance_variable_get(:@rows).size > 600
w.scroll(-100000); check "scrolls to the first one", w.instance_variable_get(:@top) == 0
s = map_scene; $game_map.interpreter.setup([RPG::EventCommand.new], 1)
B.instance_variable_set(:@requested, true); s.backlog_check_open
check "opens in the middle of a conversation", s.instance_variable_get(:@backlog_window)
def Input.trigger?(k); k == :B; end
s.update
check "Esc closes it and the conversation goes on", s.instance_variable_get(:@backlog_window).nil?

w = Window_MessageBacklog.new
long = w.wrap("a" * 200, 400, w.contents)
check "Message Backlog: a long word without spaces is cut into lines", long.join == "a" * 200 && long.size > 1 && long.all? { |l| w.contents.text_size(l).width <= 400 }
w.dispose
finish
