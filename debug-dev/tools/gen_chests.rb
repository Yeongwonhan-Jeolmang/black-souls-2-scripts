# Finds every chest and glowing pickup in the game's maps, and the zone names.
#
#   ruby tools/gen_chests.rb            compare with ChestFinder.rb and ExitLabels.rb
#   ruby tools/gen_chests.rb --write    put the tables in those scripts
require_relative '../config'
require_relative 'tables'
ARGV.replace([Cfg.mod('GodMode')])   # the harness needs some mod to load
require_relative '../emu/harness'
require_relative 'areas'

# The Chaos Dungeon's floors are random, so Chest Finder looks at those chests
# itself. The rest is the developers' own, or chests that fill up again.
TEST_MAPS = [29, 408]
LOOKS     = /\A(!Flame|!Chest|!\$_chest_\d|!\$ウィンターベル \(\d\)|死体・血・サイン|犬死体|Damage[123])\z/
CHEST     = /chest|ウィンターベル/i
SANITY    = 14                 # switch: your SEN is 0 and corpses are gone for now
# White Castletown's streets (347, 349) and rooftops (409, 410) are maps of
# their own, with each other's pickups on them. These can't be walked to there.
SKIP      = { 347 => [41], 349 => [35, 43, 56, 57, 58], 409 => [28, 37, 38, 39, 40, 50, 60, 61, 62, 64, 65, 66, 67, 68, 69, 70],
              410 => [31, 32, 33, 34, 39, 42, 44, 45, 54, 55] }

# Does this page hand something over when you search it?
def gives?(page)
  page.graphic.character_name =~ LOOKS && page.trigger == 0 &&
    page.list.any? { |c| ([126, 127, 128].include?(c.code) && c.parameters[1] == 0) || (c.code == 125 && c.parameters[0] == 0) }
end

# What a page leaves behind once you've taken it: conditions of later pages.
def leaves(page)
  list = page.list.map { |c|
    if c.code == 123 && c.parameters[1] == 0 then [[:self, c.parameters[0]]]
    elsif c.code == 121 && c.parameters[2] == 0 then (c.parameters[0]..c.parameters[1]).map { |s| [:sw, s] }
    elsif c.code == 126 && c.parameters[1] == 0 then [[:item, c.parameters[0]]]
    else [] end
  }.flatten(1).uniq
  list.include?([:self, 'A']) ? list - [[:self, 'B']] : list   # B: you ate the corpse
end

def conditions(page)
  c = page.condition
  list = []
  list << [:sw, c.switch1_id]                     if c.switch1_valid
  list << [:sw, c.switch2_id]                     if c.switch2_valid
  list << [:var, c.variable_id, c.variable_value] if c.variable_valid
  list << [:self, c.self_switch_ch]               if c.self_switch_valid
  list << [:item, c.item_id]                      if c.item_valid
  list
end

PLAIN  = [[[], :left], [[[:self, 'A']], :done]]
CORPSE = PLAIN + [[[[:self, 'B']], :none], [[[:sw, SANITY]], :later]]

rows, corpses, special, names = [], [], [], []
Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].sort.each do |file|
  id  = file[/\d+(?=\.)/].to_i
  next if TEST_MAPS.include?(id) || Areas.kind(id) == :dungeon
  map = load_data(file)
  names << [id, map.display_name] unless map.display_name.empty?
  flames, chests, dead = [], [], []
  map.events.sort.each do |i, event|
    next if (SKIP[id] || []).include?(i)
    giving = event.pages.select { |p| gives?(p) }
    after  = giving.map { |p| leaves(p) }.flatten(1).uniq
    next if giving.empty? || after.empty?
    conds  = event.pages.map { |p| conditions(p) }
    next if conds[event.pages.index(giving.last) + 1..-1].include?([])   # a page after it always wins: nobody can take it
    states = event.pages.each_with_index.map do |p, n|
      if giving.include?(p) then :left
      elsif (conds[n] & after).any? && !conds[n].include?([:item, nil]) then :done
      elsif conds[n] == [[:sw, SANITY]] then :later
      else :none
      end
    end
    next unless states.include?(:done)
    (giving.any? { |p| p.graphic.character_name =~ CHEST } ? chests : flames) << i
    case conds.zip(states)
    when PLAIN  then nil
    when CORPSE then dead << i
    else special << [[id, i], conds.zip(states)]
    end
  end
  rows << [id, flames, chests] unless flames.empty? && chests.empty?
  corpses << [id, dead] unless dead.empty?
end

row = lambda { |id, text| "    #{(id.to_s + ' ').ljust(4)}=> #{text},\n" }
Tables.put('ChestFinder', 'EVENTS', "  EVENTS = {\n" + rows.map { |id, a, b| row.call(id, "[#{a.inspect}, #{b.inspect}]") }.join + "  }\n")
Tables.put('ChestFinder', 'CORPSES', "  CORPSES = {\n" + corpses.map { |id, l| row.call(id, l.inspect) }.join + "  }\n")
Tables.put('ChestFinder', 'SPECIAL', "  SPECIAL = {\n" + special.map { |k, v| "    #{k.inspect} => #{v.inspect},\n" }.join + "  }\n")

# Place names. Two places have a name in the developers' map list only.
UNNAMED = { "Nameless Forest" => [44, 161, 162], "Mental Ward" => [50, 176] }
names += UNNAMED.map { |n, l| l.map { |m| [m, n] } }.flatten(1)
names.reject! { |id, n| n =~ /[^ -~]/ }   # the developers' own
zones = names.sort.group_by { |_, n| n }.map { |n, l| [n, l.map(&:first)] }
Tables.put('ExitLabels', 'PLACES', "  PLACES = {\n" + zones.map { |n, l| "    #{n.inspect} => #{l.inspect},\n" }.join + "  }\n")
puts "#{rows.map { |r| r[1].size + r[2].size }.inject(:+)} chests and pickups on #{rows.size} maps"
