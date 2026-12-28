# Item Giver: what is listed, and what must not be.
require_relative '../config'
ARGV.replace([Cfg.mod('ItemGiver')]) if ARGV.empty?
require_relative 'harness'
lists = Hash[ItemGiver::CATEGORIES.map { |_, s| [s, ItemGiver.list(s)] }]
puts "   " + lists.map { |s, l| "#{s} #{l.size}" }.join(', ')
check "no tab is empty", lists.values.none?(&:empty?)
all = lists.values.flatten
check "nothing listed twice", all.uniq.size == all.size
usual = lists.reject { |t, _| t == :story }.values.flatten
free  = ItemGiver::FREE_KEY_ITEMS + ItemGiver::BOSS_SOUL_IDS
check "key items only in the Story tab", usual.none? { |i| i.is_a?(RPG::Item) && i.itype_id != 1 && !free.include?(i.id) }
check "no blank or Japanese-named leftovers", all.none? { |i| i.name.strip.empty? || i.name =~ /[\p{Hiragana}\p{Katakana}\p{Han}]/ }
sold = Cfg && Dir[Cfg::DATA_COPY + '/Map[0-9]*.rvdata2'].map { |f| load_data(f).events.values }.flatten.map(&:pages).flatten.map(&:list).flatten + $data_common_events.compact.map(&:list).flatten
sold = sold.select { |c| [302, 605].include?(c.code) }.map { |c| [c.parameters[0], c.parameters[1]] }.uniq
gated = sold && (Dir[Cfg::DATA_COPY + '/Map[0-9]*.rvdata2'].map { |f| load_data(f).events.values }.flatten.map(&:pages).flatten.select { |p| p.condition.item_valid }.map { |p| p.condition.item_id }.uniq)
loose = usual.select { |i| i.is_a?(RPG::Item) && gated.include?(i.id) && !sold.include?([0, i.id]) }
check "nothing that unlocks events outside the Story tab#{loose.empty? ? '' : ": #{loose.map(&:name).join(', ')}"}", loose.empty?
tales = $data_items.compact.select { |i| i.name =~ /\A(Fairy|Folk) Tale/ }
check "all #{tales.size} fairy tales and scraps are story items", tales.size > 30 && (tales - lists[:story]).empty?
w = $data_weapons[101]; $game_party.gain_item(w, 1)
check "every item the game has is somewhere, but the divider", ($data_items.compact.reject { |i| i.name.empty? } - all).map(&:id) == [193]
check "a given weapon can be equipped", $game_party.members[0].equippable?(w)
finish
