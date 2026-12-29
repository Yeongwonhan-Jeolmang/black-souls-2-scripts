# For the route tests: walking the routes Route Finder gives. Not a test itself.
R = RouteFinder
NAMES = Hash[Dir[File.join(Cfg::DATA_COPY, 'Map[0-9]*.rvdata2')].map { |f| [f[/\d+(?=\.)/].to_i, load_data(f).display_name] }]
STARTS = R::BONFIRES.map { |b| b[1, 3] }

def goto(spot)
  $game_map.setup(spot[0]); $game_player.moveto(spot[1], spot[2]); R.origin = spot
end

# Every door in the game open: for each exit, what its last page that leads
# somewhere asks for. Not the ones that need 0 SEN (14, 15) or a date (637):
# those close others.
def open_everything
  $game_party.gain_item($data_items[47], 1); $game_party.gain_item($data_items[71], 1)
  $game_variables[38] = 60
  R::GATES.each { |pages| pages[1][0].each { |c| $game_switches[c[1]] = true } }
  10.times do
    shut = R::EXITS.each_index.select { |i| R::EXITS[i][2] == :pages && R.leads_to(i).nil? }
    break if shut.empty?
    shut.each do |i|
      conds, = R::EXITS[i][3].reverse.find { |cs, to| to && cs.none? { |c| [14, 15, 637].include?(c[1]) && c[0] == :sw } }
      (conds || []).each do |c|
        case c[0]
        when :sw   then $game_switches[c[1]] = true
        when :var  then $game_variables[c[1]] = [$game_variables[c[1]], c[2]].max
        when :self then $game_self_switches[[R::EXITS[i][0], c[1], c[2]]] = true
        when :item then $game_party.gain_item($data_items[c[1]], 1)
        when :worn then $game_party.gain_item($data_armors[c[1]], 1); $game_party.members[0].change_equip(4 + [101, 141, 152].index(c[1]), $data_armors[c[1]])
        end
      end
    end
  end
end

# Walk: only through exits that can really be walked to on that map. The
# walk is the game's own: what the player may step on, and what the events
# with a jump or a ladder in them do.
STEPS = { 1 => [0, 1], 2 => [-1, 0], 3 => [1, 0], 4 => [0, -1], 5 => [-1, 1], 6 => [1, 1], 7 => [-1, -1], 8 => [1, -1] }
$jumps = {}
def jumps(map)
  $jumps[map] ||= begin
    found = Hash.new { |h, k| h[k] = [] }
    $game_map.events.each_value do |ev|
      event = ev.instance_variable_get(:@event)
      event.pages.each do |page|
        next unless [0, 1].include?(page.trigger)
        x, y, special, first = event.x, event.y, false, true
        page.list.select { |c| c.code == 205 && c.parameters[0] == -1 }.each do |c|
          c.parameters[1].list.each do |m|
            dx, dy = m.code == 14 ? m.parameters[0, 2] : STEPS[m.code] || [0, 0]
            x += dx; y += dy; special = true if [14, 37].include?(m.code)
            (found[[event.x, event.y]] << [x, y]; first = false) if m.code == 38 && special
          end
        end
        found[[event.x, event.y]] << [x, y] if special && first
      end
    end
    found.default = nil
    found
  end
end

$walked = {}
def walkable?(i)
  seen = ($walked[[$game_map.map_id, [$game_player.x, $game_player.y]]] ||= flood([$game_player.x, $game_player.y]))
  R::EXITS[i][1].any? { |t| seen[t] }
end

# Which ways out of a tile are open, a bit for each: what Game_Map#check_passage
# answers for all four directions, from one look at the tile. Kept for a map.
def open_ways(i)
  map = $game_map
  flags = map.tileset.flags
  map.all_tiles(i % map.width, i / map.width).each do |tile|
    flag = flags[tile]
    return ~flag & 15 if flag & 0x10 == 0   # else it's drawn above you
  end
  0
end

# Everywhere you can walk to from a tile. Where a region is involved, the game
# itself is asked; everywhere else (nearly always) the tiles decide.
def flood(start)
  me, map = $game_player, $game_map
  exits = {}; R::EXITS.each { |e| e[1].each { |t| exits[t] = true } if e[0] == map.map_id }
  leaps = jumps(map.map_id)
  seen  = { start => true }; todo = [[*start, nil]]; been = { todo[0] => true }
  add   = lambda { |x, y, keep| s = [x, y, keep]; (been[s] = true; seen[[x, y]] = true; todo << s) unless been[s] }
  events = map.instance_variable_get(:@events); map.instance_variable_set(:@events, {})   # nobody stands in the way
  w      = map.width
  ways   = Hash.new { |h, i| h[i] = open_ways(i) }
  boats  = [map.boat, map.ship].select { |v| v.pos_nt?(v.x, v.y) }.map { |v| [v.x, v.y] }
  todo.each do |x, y, keep|     # grows while it runs
    (leaps[[x, y]] || []).each { |a, b| add[a, b, nil] if map.valid?(a, b) }
    here = map.region_id(x, y)
    [2, 4, 6, 8].each do |d|
      nx, ny = map.round_x_with_direction(x, d), map.round_y_with_direction(y, d)
      next unless map.valid?(nx, ny)
      to = [nx, ny]
      if exits[to] || leaps[to] then exits[to] ? seen[to] = true : add[nx, ny, nil]; next unless leaps[to] end
      there = map.region_id(nx, ny)
      if here == 0 && there == 0
        next if seen[to] && been[[nx, ny, nil]]
        next unless ways[x + y * w][d / 2 - 1] == 1 && ways[nx + ny * w][4 - d / 2] == 1 && !boats.include?(to)
        add[nx, ny, nil]
      else
        me.keep_region = keep
        add[nx, ny, KURE::RegionPass::CROSS_Region.include?(there) ? me.keep_region : nil] if me.passable?(x, y, d)
      end
    end
  end
  seen
ensure
  map.instance_variable_set(:@events, events)
end

# Follows the routes from all these spots to all these targets; gives
# [spot, target, number of exits or what went wrong]. What to do next only
# depends on where you are and where you're going, so ways that come together
# are walked once from there, and each map is set up once per spot.
def follow_all(spots, targets)
  after = {}      # [spot, target] => the next spot, or how it ended
  todo  = {}
  spots.each { |s| todo[s] = targets.dup }
  until todo.empty?
    spot, list = todo.shift
    goto(spot)
    list.each do |t|
      next if after[[spot, t]]
      to = after[[spot, t]] = next_step(t)
      (todo[to] ||= []) << t if to.is_a?(Array) && !after[[to, t]]
    end
  end
  spots.product(targets).map do |s, t|
    been, at = {}, s
    been[at] = true while (at = after[[at, t]]).is_a?(Array) && !been[at] && at != s
    [s, t, at.is_a?(Array) ? "goes in circles" : at == :here ? been.size : at]
  end
end
def next_step(t)
  return :here if R.here?(t)
  kind, path, _ = R.route(t)
  return kind unless kind == :open
  return "can't walk to the exit on M#{$game_map.map_id}" unless walkable?(path[0])
  R.leads_to(path[0])
end

# The library and what's below it: no way there on foot.
FAR = ["Library Dream", "Dungeon", "Fairy Tale Archive"]
