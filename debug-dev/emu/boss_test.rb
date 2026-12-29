# Boss Tracker: every boss, its record and its enemies against the fights in
# the game's maps.
require_relative '../config'
ARGV.replace([Cfg.mod('BossTracker')]) if ARGV.empty?
require_relative 'harness'
B = BossTracker
ALL = B::BOSSES.values.flatten
SKIP = [29, 100, 408]   # the debug room, the gallery, and Ashes Reignited, where nothing is remembered
FIGHTS = []        # [map, troop, records set by winning]
GIVEN  = Hash.new { |h, k| h[k] = [] }   # troop => items given after winning
EVENTS = []
Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].sort.each do |f|
  id = f[/\d+(?=\.)/].to_i
  load_data(f).events.each { |_, ev| ev.pages.each { |pg| EVENTS << [id, pg.list] } } unless SKIP.include?(id)
end
EVENTS.each { |id, list| list.each_with_index { |c, j|
  next unless c.code == 301 && c.parameters[0] == 0
  win = list[j + 1..-1].take_while { |x| !(x.code == 603 && x.indent == c.indent) }
  FIGHTS << [id, c.parameters[1], win.map { |x| x.code == 121 && x.parameters[2] == 0 ? (x.parameters[0]..x.parameters[1]).map { |s| [:sw, s] } : x.code == 122 && x.parameters[0] == 88 ? [[:var, 88, 3]] : [] }.flatten(1)]
  GIVEN[c.parameters[1]] |= win.map { |x| x.code == 126 && x.parameters[1] == 0 ? x.parameters[0] : nil }.compact } }
NAMES = Hash[Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].map { |f| [f[/\d+(?=\.)/].to_i, load_data(f).display_name] }]
ids = lambda { |l| l.map { |e| e.is_a?(Array) ? e[0] : e } }
turns = lambda { |t| pages = $data_troops[t].pages.map(&:list); lists = pages.map { |l| l.select { |c| c.code == 336 }.map { |c| c.parameters[1] } }
  healed = pages.map { |l| at = l.index { |c| c.code == 334 }; at ? l.select { |c| c.code == 336 }.map { |c| c.parameters[1] } : [] }
  [lists.flatten, healed.flatten] }
fights = lambda { |b| FIGHTS.select { |_, t, rec| (rec & b.records).any? && ($data_troops[t].members.map(&:enemy_id) & ids[B.enemies(b)]).any? } }
bad = ALL.map { |b|
  mine  = fights[b]
  miss  = ids[B.enemies(b)] - mine.map { |_, t, _| $data_troops[t].members.map(&:enemy_id) }.flatten
  # A second fight can follow the first one.
  also  = FIGHTS.select { |_, _, rec| (rec & b.records).any? }.map { |_, t, _| t }
  forms = also.map { |t| turns[t] }
  first = also.map { |t| $data_troops[t].members.map(&:enemy_id) }.flatten
  puts "        #{b.name.ljust(26)} #{b.where.ljust(56)} #{mine.map { |m, _, _| NAMES[m] }.uniq.join(', ')}" if ENV['SHOW']
  err = []
  err << "no fight" if mine.empty?
  err << "missing #{miss}" unless miss.empty?
  err << "refills" unless (b.refills - forms.map(&:last).flatten - first).empty?
  err << "forms" unless (b.forms - forms.map(&:first).flatten).empty?
  err.empty? ? nil : "#{b.name}: #{err.join(', ')}"
}.compact
check "#{ALL.size} bosses match their fights#{bad.empty? ? '' : ": #{bad.join(' | ')}"}", bad.empty?
bad = ALL.reject { |b| places = fights[b].map { |m, _, _| NAMES[m] }.uniq; places.any? { |n| b.where.include?(n.sub(/\AThe /, "").split(" ").last.to_s) } || b.where =~ /Graveyard|Mental Ward|attic|Nameless|Throne|Slaughter|Market|Tavern|Cathedral|Queensland/ }
check "each is where it says#{bad.empty? ? '' : ": #{bad.map { |b| [b.name, b.where, fights[b].map { |m, _, _| NAMES[m] }.uniq] }.inspect}"}", bad.empty?
check "names are unique", ALL.map(&:name).uniq.size == ALL.size
wrong = B::GIFTS.reject { |n, l| b = ALL.find { |x| x.name == n }; b && (l - fights[b].map { |_, t, _| GIVEN[t] }.flatten).empty? }.keys
check "what's given after a fight is the game's#{wrong.empty? ? '' : ": #{wrong.inspect}"}", (wrong - ["Queen of Torture Tools"]).empty?
tales = GIVEN.values.flatten.uniq.select { |i| $data_items[i].name =~ /Tale \[\S/ }
check "every tale a boss gives is listed", (tales - B::GIFTS.values.flatten - [215, 219]).empty?   # those two come from talking to someone

# Every fight that gives a Steam achievement should be on the list.
got = {}
EVENTS.each { |_, list| t = nil
  list.each { |c| t = c.parameters[1] if c.code == 301 && c.parameters[0] == 0
    t = nil if c.code == 603
    got[c.parameters[0][/set_achievement '([^']+)'/, 1]] ||= t if t && [355, 655].include?(c.code) && c.parameters[0] =~ /set_achievement/ } }
known = ALL.map { |b| ids[B.enemies(b)] + b.refills + b.forms }.flatten
left = got.reject { |_, t| ($data_troops[t].members.map(&:enemy_id) & known).any? }
check "every boss with an achievement is listed (#{got.size})#{left.empty? ? '' : ": #{left.map { |n, t| [n, $data_troops[t].members.map { |m| $data_enemies[m.enemy_id].name }.uniq] }.inspect}"}", left.empty?

find = lambda { |n| ALL.find { |b| b.name == n } }
check "nothing beaten in a new game", ALL.none? { |b| B.beaten?(b) } && B.count[0] == 0
node = find["White Rabbit Node"]
check "HP with a second bar: #{B.hp_text(node)}", B.hp_text(node) == "160,000, then a new form with 880,000"
three = find["The Three Nightmares"]
check "HP of three: #{B.hp_text(three)}", B.hp_text(three).start_with?("Bandersnatch ") && B.hp_text(three).end_with?("then forms with 200,000, 400,000 and 400,000")
flat = B.hp_text(node); $game_variables[60] = 2
check "HP follows the difficulty: #{B.hp_text(node)}", B.hp_text(node) != flat; $game_variables[60] = 0
bill = find["Lizard Bill"]
$game_switches[169] = true; a = B.state(bill); $game_switches[188] = true; b = B.state(bill); $game_switches[187] = true
check "a covenant, locked up, beaten", [a, b, B.state(bill)] == [:covenant, :jailed, :beaten]
$game_switches[59] = true; check "beaten ones count, people don't", B.count[0] == 1
check "tales have short names: #{B.drops_text(find["Mad Bird Jubjub"])}", B.drops_text(find["Mad Bird Jubjub"]).include?("Peter Pan (fairy tale)")
finish
