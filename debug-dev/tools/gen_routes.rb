# Works out which exits, bonfires and bosses you can walk to from every spot
# you can arrive at, by walking the maps with the game's own rules.
# Needs maps.json (export_maps.rb).
#
#   ruby tools/gen_routes.rb      -> work\gen\route.json, for gen_tables.py
#
# Also which chests and pickups you can't walk to from where, for ChestFinder.rb
# (compared, or put there with --write).
require_relative '../config'
require_relative 'tables'
ARGV.replace(%w[ExitLabels BonfireTeleport BossTracker ChestFinder RouteFinder].map { |m| Cfg.mod(m) })
require_relative '../emu/harness'
require_relative 'areas'
GEN = File.join(Cfg::ROOT, 'work', 'gen')

NOT_EXITS = []   # [map, event]: only look like exits
MENUS = [[317, 3]]   # the coffin: a menu that depends on the floor it came from

# Ways that open during the story: tiles with a region number, or one tile.
# GATE_PAGES says when, as event pages: [conditions, open?].
# Script "リージョン通行": floor with one of these regions can only be walked on
# while its switch is on. The same numbers mean other things on other maps.
GATES = KURE::RegionPass::SWITH_PASS.each_with_index.select { |s, _| s }.map { |s, region| [:reg, region, s[0]] }
GATE_PAGES = GATES.map { |g| [[[], nil], [[[:sw, g[2]]], 1]] }

maps = {}
Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].sort.each { |f| id = f[/\d+(?=\.)/].to_i; maps[id] = load_data(f) if Areas.kind(id) == :world || Areas::AGAIN[id] }

#--- Jumps and ladders: events that move you more than one tile
STEPS = { 1 => [0, 1], 2 => [-1, 0], 3 => [1, 0], 4 => [0, -1], 5 => [-1, 1], 6 => [1, 1], 7 => [-1, -1], 8 => [1, -1] }
jumps = Hash.new { |h, k| h[k] = [] }
maps.each do |id, map|
  map.events.each_value do |e|
    e.pages.each do |page|
      next unless [0, 1].include?(page.trigger)
      next if page.condition.switch1_valid && page.condition.switch1_id == 14   # what happens at 0 SEN
      # Often several move commands in a row: through walls is switched on in
      # the first and off in the last (elevators, ladders).
      dx = dy = 0
      jumped = through = false
      land = lambda do
        jumps[[id, e.x, e.y]] << [e.x + dx, e.y + dy] if jumped && dx.abs + dy.abs > 1
        dx = dy = 0
        jumped = through = false
      end
      page.list.select { |c| c.code == 205 && c.parameters[0] == -1 }.each do |c|
        c.parameters[1].list.each do |m|
          step = m.code == 14 ? m.parameters[0, 2] : STEPS[m.code] || [0, 0]
          dx += step[0]
          dy += step[1]
          jumped  = true if [14, 37].include?(m.code)   # a jump, or walking through things
          through = true if m.code == 37
          through = false if m.code == 38
        end
        land.call unless through
      end
      land.call
    end
  end
end
jumps.default = nil

#--- Exits: tiles side by side that work the same are one exit
def page_info(event_id, page, pick = 0)
  c = page.condition
  conds = []
  conds << [:sw, c.switch1_id]                     if c.switch1_valid
  conds << [:sw, c.switch2_id]                     if c.switch2_valid
  conds << [:var, c.variable_id, c.variable_value] if c.variable_valid
  conds << [:self, event_id, c.self_switch_ch]     if c.self_switch_valid
  conds << [:item, c.item_id]                      if c.item_valid
  list = page.list
  return [[conds, nil]] if ![0, 1].include?(page.trigger) || list.any? { |q| q.code == 301 }
  leads(list, pick).map { |more, to| [conds + more, to] }
end

# Switches a common event sets just before they're asked for: is this ring worn?
WORN = { 390 => 141, 23 => 101, 26 => 152 }   # switch => ring

# Where a list of commands takes you, as [[conditions, place], ...] with the
# last one whose conditions hold counting. Follows its if and else branches
# on switches, variables and items; in others, the branch that takes you
# somewhere. In choices, the pick-th one of those: a menu of places counts as
# an exit for each.
def leads(list, pick)
  read = lambda do |i, indent, to|      # => [place, [[conditions, place]], next line]
    more = []
    while i < list.size
      c = list[i]
      break if c.indent < indent
      if c.code == 201 && c.parameters[0] == 0
        to, more = c.parameters[1, 3], []
      elsif c.code == 111
        yes, yes_more, i = read.call(i + 1, indent + 1, to)
        no, no_more = to, []
        i += 1 while list[i].code == 0 || list[i].indent > indent
        no, no_more, i = read.call(i + 1, indent + 1, to) if list[i].code == 411
        q = c.parameters
        cond = case q[0]
               when 0 then WORN[q[1]] ? [:worn, WORN[q[1]]] : [:sw, q[1]]
               when 1 then [:var, q[1], q[3]] if q[2] == 0 && q[4] == 1
               when 8 then [:item, q[1]]
               end
        if cond
          yes, no, yes_more, no_more = no, yes, no_more, yes_more if q[0] == 0 && q[2] == 1
          more = no_more + [[[cond], yes]] + yes_more.map { |a, b| [[cond] + a, b] } if yes != no || (yes_more + no_more).any?
          to = no
        else
          to, more = yes != to ? [yes, yes_more] : [no, no_more]
        end
        next
      elsif c.code == 102
        ways = []
        i += 1
        while list[i].code != 404 || list[i].indent != indent
          next i += 1 unless [402, 403].include?(list[i].code) && list[i].indent == indent
          there, there_more, i = read.call(i + 1, indent + 1, to)
          ways << [there, there_more] if there != to || there_more.any?
        end
        ways.uniq!
        to, more = ways[ways.size > 1 ? pick : 0] || [nil, []] unless ways.empty?
      end
      i += 1
    end
    [to, more, i]
  end
  to, more, = read.call(0, 0, nil)
  [[[], to]] + more
end

# Two events are the same exit if they lead to the same map at the same time.
def same_exit?(a, b)
  (a[0][0] - b[0][0]).abs <= 1 && (a[0][1] - b[0][1]).abs <= 1 &&
    [a, b].map { |e| e[1].map { |conds, to| [conds.map { |c| c[0] == :self ? :self : c }, to && to[0]] } }.uniq.size == 1
end

exits = []   # [map, tiles, pages]
# Script "リージョンイベント": stepping on a region can run a common event. On
# some maps that's how you leave. Falling to your death isn't leaving.
def region_exits(map)
  list = []
  map.note.scan(/RCE:(\d+),(\d+),/).each do |region, event|
    commands = $data_common_events[event.to_i].list
    to = commands.find { |c| c.code == 201 && c.parameters[0] == 0 }
    next if to.nil? || commands.any? { |c| c.code == 117 && c.parameters[0] == 11 }
    map.width.times { |x| map.height.times { |y| list << [[x, y], [[[], to.parameters[1, 3]]]] if map.data[x, y, 3] >> 8 == region.to_i } }
  end
  list
end

maps.each do |id, map|
  left = map.events.sort.reject { |i, _| NOT_EXITS.include?([id, i]) }.map { |i, e|
    if MENUS.include?([id, i])
      places = e.pages.map { |p| p.list.select { |c| c.code == 201 }.map { |c| c.parameters[1, 3] } }
      next places.flatten(1).uniq.map { |to| [[e.x, e.y], e.pages.each_index.map { |n| [page_info(i, e.pages[n])[0][0], places[n].include?(to) ? to : nil] }] }
    end
    ways = (0..7).map { |pick| e.pages.map { |p| page_info(i, p, pick) }.flatten(1) }.uniq
    ways.map { |pages| [[e.x, e.y], pages] }
  }.flatten(1)
  left += region_exits(map)
  left = left.reject { |_, pages| pages.all? { |_, to| to.nil? } }
  until left.empty?
    group = [left.shift]
    group.each do |a|   # grows while it runs
      near = left.select { |b| same_exit?(b, a) }
      group.concat(near)
      left -= near
    end
    middle = group.sort_by { |tile, _| tile }[group.size / 2]
    exits << [id, group.map(&:first), middle[1]]
  end
end

on_map = Hash.new { |h, k| h[k] = [] }
exits.each_with_index { |e, i| on_map[e[0]] << i }

#--- Bonfires, from the game's own warp list, and bosses
fires = KURE::ShortMove::MOVE_LIST.select { |_, place| maps[place[0]] }.map { |(name, shown, _, _), place| place[0, 3] + [name, shown] }
bosses = []
JSON.parse(File.read(File.join(GEN, 'maps.json'))).each { |k, m| m['boss'].each { |b| bosses << [k.to_i] + b[0, 4] } if maps[k.to_i] }
points = Hash.new { |h, k| h[k] = [] }
fires.each_with_index  { |f, i| points[f[0]] << [[:f, i], f[1], f[2]] }
bosses.each_with_index { |b, i| points[b[0]] << [[:b, i], b[1], b[2]] }

arrivals = (exits.map { |e| e[2].map(&:last) }.flatten(1).compact.select { |to| maps[to[0]] } + fires.map { |f| f[0, 3] }).uniq

#--- Walking
$open = []
def open_gates(list)
  $open = list
  GATES.each_with_index { |g, i| $game_switches[g[2]] = list.include?(i) if g[0] == :reg }
end

# Steps to every tile you can get to. Exits are touched, not walked through.
def walk(id, start, hot, jumps)
  steps = { start => 0 }
  todo  = [[*start, nil, 0]]
  seen  = { [*start, nil] => true }
  add   = lambda { |to, n| (seen[to] = true; steps[to[0, 2]] ||= n; todo << [*to, n]) unless seen[to] }
  until todo.empty?
    x, y, under, n = todo.shift
    next if hot[[x, y]] && n > 0
    (jumps[[id, x, y]] || []).each { |to| add.call([*to, nil], n + 1) }
    [2, 4, 6, 8].each do |d|
      to = [$game_map.round_x_with_direction(x, d), $game_map.round_y_with_direction(y, d)]
      next unless $game_map.valid?(*to)
      go = hot[to] || jumps[[id, *to]] ? [*to, nil] : RouteFinder.step(x, y, under, d)
      add.call(go, n + 1) if go
    end
  end
  steps
end

chest_ways = Hash.new { |h, k| h[k] = {} }   # [map, event] => { spot => gates, or nil }
NEXT_TO = [[0, 0], [0, 1], [0, -1], [1, 0], [-1, 0], [0, 2]]
reach = {}
split = []
arrivals.group_by(&:first).each do |id, spots|
  $game_map.setup(id)
  hot = {}
  on_map[id].each { |i| exits[i][1].each { |t| hot[t] = true } }
  regions = (0...$game_map.width).map { |x| (0...$game_map.height).map { |y| $game_map.region_id(x, y) } }.flatten.uniq
  gates = (0...GATES.size).select { |i| g = GATES[i]; g[0] == :reg ? regions.include?(g[1]) : g[1] == id }
  tries = [[]] + gates.map { |i| [i] } + (gates.size > 1 ? [gates] : [])   # closed first, so a gate is only listed if it's needed
  spots.each do |spot|
    ways, near = {}, {}
    tries.each do |open|
      open_gates(open)
      steps = walk(id, spot[1, 2], hot, jumps)
      on_map[id].each { |i| d = exits[i][1].map { |t| steps[t] }.compact.min; ways[i] ||= [i, d] + open if d }
      ChestFinder.all_on(id).each do |e|
        ev = maps[id].events[e]
        near_it = [[0, 0], [0, 1], [0, -1], [1, 0], [-1, 0]].any? { |a, b| steps[[ev.x + a, ev.y + b]] }
        chest_ways[[id, e]][spot] ||= open if near_it
      end
      points[id].each { |k, x, y| d = NEXT_TO.map { |a, b| steps[[x + a, y + b]] }.compact.min; near[k] ||= [k, d] + open if d }
    end
    reach[spot] = [ways.values, near.values]
  end
  ChestFinder.all_on(id).each { |e| spots.each { |s| chest_ways[[id, e]][s] ||= nil } }
  open_gates([])
  found = spots.map { |s| reach[s][0].map(&:first).sort }.uniq
  split << id if found.size > 1 || found[0].size < on_map[id].size
end

File.write(File.join(GEN, 'route.json'), JSON.dump(exits: exits, fires: fires, boss: bosses, reach: reach.to_a, split: split, gates: GATE_PAGES))

no_way, gated = Hash.new { |h, k| h[k] = [] }, {}
chest_ways.each do |(id, e), ways|
  can = ways.values.compact
  gated[[id, e]] = can[0] if !can.empty? && can.none?(&:empty?)
  ways.each { |spot, open| no_way[spot] << e if open.nil? }
end
Tables.put('ChestFinder', 'NO_WAY', "  NO_WAY = {\n" + no_way.map { |s, l| "    #{s.inspect} => #{l.inspect},\n" }.join + "  }\n")
puts "Chests behind a gate (ChestFinder doesn't know about those): #{gated.keys.inspect}" unless gated.empty?
puts "Chests you can't walk to at all: #{chest_ways.select { |_, w| w.values.compact.empty? }.map(&:first).inspect}"

#--- Can everything be reached from the first bonfire, with every door open?
START = 1   # Crash Chamber, where the story begins
seen = { fires.find { |f| f[0] == START }[0, 3] => true }
todo = seen.keys
while (spot = todo.shift)
  (reach[spot] || [[]])[0].each { |i, *_| exits[i][2].map(&:last).compact.each { |to| (seen[to] = true; todo << to) if maps[to[0]] && !seen[to] } }
end
found = seen.keys.map { |s| (reach[s] || [[], []])[1].map(&:first) }.flatten(1).uniq
puts "#{exits.size} exits, #{fires.size} bonfires"
puts "Maps you can't get to: #{(maps.keys - seen.keys.map(&:first)).map { |m| "#{m} #{maps[m].display_name}" }.inspect}"
puts "Bonfires you can't get to: #{((0...fires.size).to_a - found.select { |k, _| k == :f }.map(&:last)).map { |i| fires[i][3] }.inspect}"
