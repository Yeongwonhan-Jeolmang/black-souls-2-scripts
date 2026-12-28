# Infinite Flasks, and resting from Bonfire Teleport.
require_relative '../config'
ARGV.replace(%w[InfiniteFlasks BonfireTeleport].map { |m| Cfg.mod(m) }) if ARGV.empty?
require_relative 'harness'
module Setting; attr_accessor :set; def opt(n); (@set ||= {}).fetch(n) { const_get(n) }; end; end
[InfiniteFlasks, BonfireTeleport].each { |m| m.singleton_class.send(:remove_method, :opt); m.extend(Setting); m.set = {} }
P = $game_party; herb, mana, other = $data_items[1], $data_items[2], $data_items[3]
def have(i); $game_party.item_number(i); end

puts "== Infinite Flasks"
$game_variables[1], $game_variables[2] = 5, 3
P.gain_item(herb, 5); P.gain_item(mana, 3); P.gain_item(other, 2)
InfiniteFlasks.set = { :ENABLED => false }
P.consume_item(herb); check "off: a flask is used up", have(herb) == 4
InfiniteFlasks.set = {}
P.consume_item(herb); P.consume_item(mana); P.consume_item(other)
check "on: flasks aren't, other items are", have(herb) == 4 && have(mana) == 3 && have(other) == 1
InfiniteFlasks.refill
check "on: filled up to what a bonfire gives", have(herb) == 5
P.gain_item(herb, 2); InfiniteFlasks.refill
check "on: never takes extra ones away", have(herb) == 7
P.lose_item(herb, 2)
InfiniteFlasks.set = { :REFILL_ONLY => true }
3.times { P.consume_item(herb) }; a = have(herb)
BattleManager.setup(3, true, true); (BattleManager.battle_end(0) rescue puts("   " + $!.message))
check "refill only: used up, then back after the battle", a == 2 && have(herb) == 5

puts "== Rest here"
InfiniteFlasks.set = { :ENABLED => false }
hero = P.members[0]
$game_map.setup(2); $game_variables[29], $game_variables[30], $game_variables[31] = 1, 2, 10
hurt = lambda { hero.add_state(2); hero.instance_variable_set(:@hp, 1); P.lose_item(herb, 99) }
hurt.call; BonfireTeleport.rest
check "heals, cures and refills", hero.hp == hero.mhp && !hero.state?(2) && have(herb) == 5
check "doesn't move your respawn point", [29, 30, 31].map { |v| $game_variables[v] } == [1, 2, 10]
check "offered with no bonfire lit", BonfireTeleport.choices == []
BonfireTeleport.set = { :ALLOW_REST => false }
check "switched off: nothing to open without a bonfire", BonfireTeleport.choices.nil?
BonfireTeleport.set = {}; $game_switches[127] = true
check "on the map: rest and travel", BonfireTeleport.choices.size == 1 && BonfireTeleport.rest?
$game_map.setup(178)
check "in a closed route: rest only", BonfireTeleport.choices == [] && BonfireTeleport.rest?
$game_system.menu_disabled = true
check "menu disabled: neither", BonfireTeleport.choices.nil?
$game_system.menu_disabled = false; $game_map.setup(2)
sc = map_scene; SceneManager.call(Scene_BonfireTeleport); s = SceneManager.scene
s.prepare(BonfireTeleport.choices); s.start
l = s.instance_variable_get(:@list_window)
hurt.call; l.select(0); s.on_rest
check "the list's first line rests and stays open", l.item_max == 2 && hero.hp == hero.mhp && l.active && SceneManager.scene.equal?(s)
finish
