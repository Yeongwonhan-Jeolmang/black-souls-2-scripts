# What helps you plan and win a fight: the Break alert, big attacks in Turn
# Order and Damage Preview, "Am I ready?" in Boss Tracker, gear suggestions in
# Loadouts, Quest Tracker's "What now?", and Kill Confirm's other choices.
require_relative 'harness'
require_relative 'talk'
require_relative 'battle_kit'
class Scene_MenuBase; def create_background; end; def dispose_background; end; end
def win(s, n); s.instance_variable_get(n); end
def show(klass); map_scene; $HELD = []; Input.update; SceneManager.call(klass); s = SceneManager.scene; s.start; s; end
def key(*keys); keys.each { |k| s = SceneManager.scene; next if s.is_a?(Scene_Map); $HELD = []; Input.update; $HELD = [k]; s.update; $HELD = []; 2.times { s.update if SceneManager.scene.equal?(s) } }; end
[GodMode, OneHitKill].each { |m| m.instance_variable_set(:@enabled, false) }

puts "A charged attack, played with keys"
ends = [true, false].map do |brk|
  fresh(2); srand 7
  b = Fight.new(174) { |f| f.me.define_singleton_method(:mhp) { 6000 }; f.me.recover_all }
  seen = []; broke = nil
  40.times do
    break if b.over?
    if EnemyWeakness.charging?(b.foes[0])
      seen << [b.text(:breakalert), b.text(:turnorder), b.text(:damagedanger)]
      if brk then b.command(:skill); b.pick("Break"); b.press(:C); broke = b.foes[0].state?(8) if broke.nil?; next end
    end
    b.command(:attack); b.press(:C)
  end
  [seen, broke, b.friends.empty? || b.me.hp <= 1]
end
seen = ends.map(&:first).flatten(1)
check "all three say so (#{seen.size} times): #{seen[0].inspect}", !seen.empty? && seen.all? { |a, t, d| a.include?("use Break now!") && t.include?("before the big attack") && t.include?("Beast!") && d.include?("It would kill you") }
check "Break stops it, without Break you lose", ends[0][1] == true && !ends[0][2] && ends[1][2]

puts "Every charge in the game"
fresh(2); hero = $game_party.leader
fake = lambda { |id| $game_troop.setup(174); f = Game_Enemy.new(0, id); $game_troop.instance_variable_set(:@enemies, [f]); $game_party.instance_variable_set(:@in_battle, true); $game_party.members.each(&:on_battle_start); f.on_battle_start; f }
adds = $data_skills.compact.select { |s| s.scope == 11 && s.effects.any? { |e| e.code == 21 && EnemyWeakness::CHARGES.include?(e.data_id) } }
bad, n, open = [], 0, 0
$data_enemies.compact.each do |e|
  (e.actions.map(&:skill_id).uniq & adds.map(&:id)).each do |id|
    pays = e.actions.select { |a| a.condition_type == 4 && $data_skills[id].effects.any? { |x| x.code == 21 && x.data_id == a.condition_param1 } }
    f = fake.call(e.id); $game_switches[24] = false
    bad << [e.name, :early] if EnemyWeakness.charging?(f)
    $data_skills[id].effects.each { |x| f.add_state(x.data_id) if x.code == 21 }
    $game_switches[24] = $data_skills[id].effects.any? { |x| x.code == 44 }
    next if pays.empty? && e.actions.none? { |a| a.condition_type == 6 && a.condition_param1 == 24 }
    n += 1
    bad << [e.name, :missed] unless EnemyWeakness.charging?(f) && TurnOrder.charging?(f)
    text, kind = EnemyWeakness.alert(hero)
    works = hero.skills.any? { |s| s.id == 13 } && f.state_rate(8) * f.luk_effect_rate(hero) >= 0.5 && !f.state_resist?(8)
    open += 1 if works
    bad << [e.name, text] unless works ? kind == :now : kind == :bad
  end
end
$game_switches[24] = false
check "#{n} of them, Break works on #{open}#{bad.empty? ? '' : ": #{bad.first(4).inspect}"}", bad.empty? && n > 50 && open.between?(30, n - 1)

puts "Strongest next"
bad, n = [], 0
$data_enemies.compact.each do |e|
  next if e.name.strip.empty? || e.actions.empty?
  f = fake.call(e.id)
  best = DamagePreview.strongest(hero)
  # What the game itself picks, many times, is never stronger.
  12.times do
    f.make_actions
    f.instance_variable_get(:@actions).each do |a|
      s = a.item
      next unless s && DamagePreview.attack?(s)
      x = DamagePreview.numbers(f, s, hero); d = x.high * x.hits
      n += 1
      bad << [e.name, s.name, d, best && best[2]] if d > (best ? best[2] : 0)
    end
  end
end
check "never less than what #{n} chosen attacks do#{bad.empty? ? '' : ": #{bad.uniq.first(4).inspect}"}", bad.empty? && n > 2000

$game_party.instance_variable_set(:@in_battle, false)

puts "Am I ready?"
fresh(2); hb = BossTracker::BOSSES[:story][0]
order = [:no, :risky, :heal, :yes]
v = [1, 5, 10, 40].map { |l| hero = $game_party.leader; hero.change_level(l, false); order.index(BossFight.plan(hb).verdict) }
check "better with every level: #{v.map { |x| order[x] }.inspect}", v == v.sort && v.last == 3 && v.first < 3
# The turns it says, against turns really needed: attacks until it's beaten.
$game_party.leader.change_level(10, false); hero = $game_party.leader
f = Game_Enemy.new(0, 186); need = BossFight.turns(hero, f, f.mhp)
real = (1..30).map { |i| srand i; f = Game_Enemy.new(0, 186); s = BossFight.attacks(hero, f)[0][0]; k = 0; (f.item_apply(hero, s); k += 1) while f.hp > 0 && k < 500; k }
avg = real.inject(:+) / 30.0
check "turns: says #{need}, takes #{avg.round(1)} on average", (need - avg).abs < avg * 0.25 + 1
s = show(Scene_BossTracker); key(:C); check "Enter opens it", win(s, :@plan_window) && !win(s, :@list_window).visible
key(:B); check "  Esc goes back to the list", win(s, :@plan_window).nil? && win(s, :@list_window).active && SceneManager.scene.equal?(s)
$game_party.gain_item($data_items.compact.find { |i| i.name == "Firebomb" }, 3); $game_party.gain_item($data_weapons[222], 1)
tools = BossFight.tools(hb)
check "what hits its weakness: #{tools.map { |t| [t.item.name, t.names, t.damage] }.inspect}", tools.any? { |t| t.item.name == "Firebomb" && t.names == ["Fire"] } && tools.any? { |t| t.item.id == 222 && t.names == ["Beast-slaying"] }
check "  nothing changed for you", hero.weapons.none? { |w| w.id == 222 }

puts "Suggested gear"
[133, 111, 210].each { |i| $game_party.gain_item($data_weapons[i], 1) }; $data_armors.compact.select { |a| !a.name.empty? }.each_slice(9) { |l| $game_party.gain_item(l[0], 1) }
all = lambda { Hash[($data_weapons.compact + $data_armors.compact).map { |x| [x, $game_party.item_number(x) + hero.equips.count(x)] }.reject { |_, k| k == 0 }] }
bad = []
[0, 1, 5, 9].each do |i|
  b = BossTracker::BOSSES[:story][i]; before = all.call; worn = hero.equips.dup
  gear = Loadouts.suggest(b); bad << [b.name, :changed] unless hero.equips == worn && all.call == before
  was = BossFight.score(b, hero)
  lost = Loadouts.wear_gear(gear)
  bad << [b.name, :lost, lost.map(&:name)] unless lost.empty? && all.call == before
  bad << [b.name, :worse, was, BossFight.score(b, hero)] if BossFight.score(b, hero) < was * 0.999
end
check "better or the same, nothing lost or made#{bad.empty? ? '' : ": #{bad.inspect}"}", bad.empty?
check "  and your sets stay", Loadouts.sets.compact.empty?
s = show(Scene_Loadouts); win(s, :@list_window).select(5); s.update; key(:C); check "in the list: a boss", win(s, :@bosses_window).visible
key(:C); check "  shows it", win(s, :@gear); key(:DOWN); check "  another boss: gone", win(s, :@gear).nil?; key(:C, :C); check "  puts it on", win(s, :@list_window).active && hero.equips[0]
b1 = win(s, :@bosses_window).item_max; $game_switches[56] = true; check "  not beaten ones", Loadouts.bosses.size == b1 - 1

puts "What now?"
fresh(2, 24, 57); RouteFinder.origin = [2, 24, 57]
r = QuestTracker.rows(:now); check "at the start: #{r.map { |x| x[0] }.inspect}", r.any? { |x| x[0] =~ /\ANext main boss/ }
QuestTracker::GOALS.each { |g| (BossTracker::BOSSES[:story].find { |b| b.name == g.name }.records == [[:sw, g.done]]) or check("#{g.name}: its switch", false) }
check "all 18 main bosses, as in Boss Tracker", QuestTracker::GOALS.map(&:name).sort == BossTracker::BOSSES[:story].map(&:name).sort
bad = []
srand 3
20.times do
  QuestTracker::GOALS.each { |g| $game_switches[g.done] = rand < 0.5 }
  RouteFinder::BONFIRES.each { |b| $game_switches[b[4]] = rand < 0.5 }
  QuestTracker.rows(:now).each_with_index do |x, i|
    t = QuestTracker.route_target(:now, i)
    bad << [x[0], :none] if x[0] =~ /boss:|Or:|Tale:/ && t.nil?
    bad << [x[0], :closed] if t && x[1] != "Not open yet" && RouteFinder.route(t)[0] != :open && !RouteFinder.here?(t) && !RouteFinder.from_bonfire(t)
    g = QuestTracker::GOALS.find { |q| x[0].end_with?(": #{q.name}") }; bad << [x[0], :beaten] if g && $game_switches[g.done]
  end
end
check "only what's left and what you can get to#{bad.empty? ? '' : ": #{bad.uniq.first(4).inspect}"}", bad.empty?
fresh(2, 24, 57); s = show(Scene_QuestTracker); key(:C); check "Enter leads there: #{RouteFinder.guide.inspect}", RouteFinder.guide && SceneManager.scene.is_a?(Scene_Map)
fresh(2); $game_party.gain_item($data_items[201], 1); check "a tale to return is on it", QuestTracker.rows(:now).any? { |x| x[0] =~ /\AReturn / }

puts "Kill Confirm: other choices"
class Cw < Window_ChoiceList; def initialize; super(Struct.new(:y, :height) { def on_show_fast; end }.new(360, 120)); end; end
[KillConfirm, CovenantGuard, NoHScenes].each { |m| ModSettings.set_opt(m, :ENABLED, m == KillConfirm) }
def lists; @lists ||= Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].sort.map { |f| id = f[/\d{3}/].to_i; load_data(f).events.values.map { |e| e.pages.map { |p| [id, e.id, p.list] } }.flatten(1) }.flatten(1) + $data_common_events.compact.map { |c| [0, 0, c.list] }; end
asks = Hash.new { |h, k| h[k] = [] }; wrong = []
lists.each do |m, ev, l|
  l.each_index.select { |n| l[n].code == 102 }.each do |n|
    fresh(2); $game_map.instance_variable_set(:@map_id, m)
    it = Game_Interpreter.new; { :@map_id => m, :@event_id => ev, :@list => l, :@index => n, :@indent => l[n].indent, :@branch => {} }.each { |k, v| it.instance_variable_set(k, v) }
    KillConfirm.look(l, n); KillConfirm.read(it)
    KillConfirm.choices(l, n).each { |_, t| next if t =~ /\AKill\b/ || !KillConfirm.ask?([t], 0); asks[[m, t]] << KillConfirm.title(t) }
  end
end
asks.each { |k, v| puts "        #{k.inspect}  #{v.uniq.join(' / ')}" } if ENV['SHOW']
check "asks at #{asks.size} choices, 'Finish him off' too: #{asks[[108, 'Finish him off']].uniq.inspect}", asks[[108, "Finish him off"]].uniq == ["You'd lose Vernai for good."]
check "  not when every answer loses the same person", asks.keys.none? { |m, _| m == 361 } && asks.key?([261, "I'm sorry, Vernai"])   # Carnacki; with Vernai a third answer saves him
m, ev, l = lists.find { |a, _, x| a == 108 && x.any? { |c| c.code == 402 && c.parameters[1] =~ /Finish him off/ } }
at = l.index { |c| c.code == 402 && c.parameters[1] =~ /Finish him off/ }; n = (0...at).to_a.reverse.find { |i| l[i].code == 102 && l[i].indent == l[at].indent }
fresh(2); $game_message.clear; it = Game_Interpreter.new; { :@map_id => m, :@event_id => ev, :@list => l, :@index => n, :@indent => l[n].indent, :@branch => {} }.each { |k, v| it.instance_variable_set(k, v) }
it.setup_choices(Marshal.load(Marshal.dump(l[n].parameters))); w = Cw.new; w.start; w.openness = 255
pick = lambda { |k| $HELD = []; Input.update; $HELD = [k]; Input.update; w.update; $HELD = []; Input.update }
i = $game_message.choices.index { |t| t =~ /Finish him off/ }; was = $game_message.choices.dup; w.select(i); pick[:C]
check "  the cursor starts on No: #{$game_message.choices.inspect}", $game_message.choices == ["No", "Yes, do it"] && w.index == 0
pick[:C]; check "  No goes back", $game_message.choices == was && w.index == i
ModSettings.set_opt(KillConfirm, :LOSSES, false); check "  off in the Mod Menu", !KillConfirm.ask?(was, i)
$game_message.clear
finish
