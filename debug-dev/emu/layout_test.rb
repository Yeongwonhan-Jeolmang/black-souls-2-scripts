# Does all the text in the mods' screens fit? Widths are measured from the
# game's own font. The engine squeezes text that is too wide; up to 5% isn't
# noticeable, anything more is reported (20% for the longest item names).
require_relative 'harness'
KURE::ShortMove::MOVE_LIST.each { |m| $game_switches[m[0][1]] = true }
$game_party.gain_gold(99_999_999)
def tight(label)
  w = $WINDOWS.reject(&:disposed?).select { |x| x.contents }
  bad = w.map { |x| x.contents.ops.select { |o| o[0] == 'text' && o[5].strip.size > 0 && o[11] > o[3] * 1.05 }.map { |o| "#{o[5]} (#{o[11]} in #{o[3]})" } }.flatten.uniq
  off = w.select { |x| x.visible && (x.x < 0 || x.y < 0 || x.x + x.width > 640 || x.y + x.height > 480) }
  check "#{label}: text fits#{bad.empty? ? '' : ': ' + bad.first(6).join(' | ')}", bad.empty?
  check "#{label}: windows are on screen", off.empty?
  # What's drawn past the bottom of a window's picture never shows up.
  cut = w.map { |x| x.contents.ops.select { |o| o[0] == 'text' && o[5].strip.size > 0 && o[2] + o[4] > x.contents.height }.map { |o| "#{x.class}: #{o[5]}" } }.flatten
  check "#{label}: nothing is cut off at the bottom#{cut.empty? ? '' : ': ' + cut.first(4).join(' | ')}", cut.empty?
end
def open_scene(klass)
  $WINDOWS.clear; map_scene; SceneManager.call(klass); s = SceneManager.scene
  s.prepare(BonfireTeleport.destinations) if s.respond_to?(:prepare) && klass != Scene_ModMenu
  s.start; s
end
s = open_scene(Scene_ModMenu); tight("Mod Menu")
l = s.instance_variable_get(:@list)
ModMenu.entries.each_with_index { |e, i| l.select(i); tight("Mod Menu help, #{e.label}") }
ModMenu.entries.each_with_index { |e, i| next if e.options.empty?; l.select(i); s.on_options; o = s.instance_variable_get(:@options); e.options.each_index { |k| o.select(k); tight("options of #{e.label}") }; s.on_options_close }
s = open_scene(Scene_BonfireTeleport); tight("Bonfire Teleport")
MessageBacklog.log.clear; MessageBacklog.add(:say, "Duchess Margaret von Tyrol", ["A line " * 30], "", 0); MessageBacklog.add(:choice, nil, ["Yes"], "", 0)
names = $data_weapons.compact.select { |x| !x.name.empty? && $game_party.members[0].equippable?(x) }.sort_by { |x| -x.name.size }
rings = $data_armors.compact.select { |x| x.etype_id == 4 && !x.name.empty? }.sort_by { |x| -x.name.size }
$data_skills.compact.select { |x| x.stype_id == 1 && x.name.size > 0 }.each { |x| Loadouts.hero.learn_skill(x.id) }
5.times { |i| Loadouts.sets[i] = { :gear => [[:w, names[i].id]] + [1, 2, 3].map { |k| [:a, $data_armors.compact.select { |x| x.etype_id == k && !x.name.empty? }.sort_by { |x| -x.name.size }[i].id] } + rings[i * 4, 4].map { |r| [:a, r.id] }, :hide => [] } }
s = open_scene(Scene_ModMenu); l = s.instance_variable_get(:@list)
ModSettings.set(:mm_preset_1, ModMenu.now(ModMenu.entries)); ModSettings.set(:mm_preset_undo, ModMenu.now(ModMenu.entries))
(ModMenu::GROUPS.size + 2).times { s.turn(1); l.item_max.times { |i| l.select(i); tight("Mod Menu page #{s.instance_variable_get(:@page)}, #{l.entry.label}") } }
l.select(l.entries.index { |e| e.label == "My preset 1" }); s.on_options; tight("Mod Menu, own preset"); s.on_options_close
s = open_scene(Scene_Loadouts); w = s.instance_variable_get(:@list_window)
5.times { |i| w.select(i); s.update; tight("Loadouts #{i + 1}") }
$game_party.gain_item(names[0], 1)
s.on_set; tight("Loadouts menu"); s.on_spells; tight("Loadouts spells"); s.on_spells_close; s.on_menu_close
s = open_scene(Scene_MessageBacklog); tight("Message Backlog")
s = open_scene(Scene_SoulEditor); tight("Soul Editor")
c = s.instance_variable_get(:@command)
3.times { |i| c.select(i); s.on_command; s.instance_variable_get(:@amount).set_number(99_999_999); tight("Soul Editor amount"); s.on_amount_cancel }
ModSettings.set_opt(ItemGiver, :ALLOW_STORY_ITEMS, true)
s = open_scene(Scene_ItemGiver); tight("Item Giver")
ItemGiver.categories.each { |label, sym|
  w = s.instance_variable_get(:@list_window); w.category = sym
  seen = []
  ItemGiver.list(sym).each_index { |i| next unless i % 10 == 0; w.top_row = i; seen += w.contents.ops.select { |o| o[0] == 'text' && o[11] > o[3] * 1.2 }.map { |o| o[5] } }
  check "Item Giver, #{label}: names fit#{seen.empty? ? '' : ': ' + seen.uniq.first(5).join(' | ')}", seen.empty? }
finish
