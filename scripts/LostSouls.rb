#==============================================================================
# ** Lost Souls Marker                        BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    After you die, a line at the bottom left says how many souls you left
#    behind and where. On that map a blue arrow points to them, until you've
#    picked them up.
#
#    With the Route Finder mod, its "Lost souls" page leads you back to them
#    exit by exit. With the World Map mod, they're marked there with a blue
#    dot.
#
#  GOOD TO KNOW
#    - Some areas, like the attic and the Chaos Dungeon, have no spot for
#      them. The line then says "gone for good".
#    - Dying again still loses the ones you left before.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module LostSouls
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED    = true    # false = don't show anything
  SHOW_LINE  = true    # the line at the bottom left
  SHOW_ARROW = true    # the blue arrow
  AUTO_GUIDE = false   # true = the Route Finder starts leading you by itself

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  DROPPED  = 69                  # switch: souls are lying somewhere
  AMOUNT   = 19                  # variables
  PLACE    = [21, 22, 23]        # map, x, y
  PICK_UP  = 32                  # the common event that gives them back

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # [map, x, y], or nil if there's nothing to get.
  def self.place
    return nil unless $game_switches[DROPPED] && amount > 0
    PLACE.map { |v| $game_variables[v] }
  end

  def self.amount; $game_variables[AMOUNT].to_i; end

  # Can they be picked up there? Only on maps that have an event for it, the
  # first one (script "ソウル回収").
  def self.reachable?(map)
    look_at(map)[0]
  end

  def self.zone(map)
    name = look_at(map)[1]
    return name unless name.empty?
    other = defined?(RouteFinder) ? RouteFinder.zone(map) : ""
    other.empty? || other == "Somewhere else" ? "another place" : other
  end

  # [an event for them?, the map's name], read once for the last map asked for
  def self.look_at(map)
    return @looked if @looked_at == map
    data   = load_data(sprintf("Data/Map%03d.rvdata2", map))
    first  = data.events[1] && data.events[1].pages[0].list[0]
    @looked_at = map
    @looked = [!first.nil? && first.code == 117 && first.parameters[0] == PICK_UP, data.display_name]
  rescue StandardError
    @looked_at = map
    @looked = [false, ""]
  end

  def self.comma(n); n.to_s.reverse.scan(/\d{1,3}/).join(",").reverse; end

  def self.text
    map = place[0]
    where = map == $game_map.map_id ? "on this map" : "in #{zone(map)}"
    "#{comma(amount)} lost souls #{where}#{reachable?(map) ? '' : ", gone for good"}"
  end

  # Starts the Route Finder once for each time you die.
  def self.check_new
    now  = place
    seen = $game_system.instance_variable_get(:@lostsouls_seen)
    return if now == seen
    $game_system.instance_variable_set(:@lostsouls_seen, now)
    return unless now && opt(:AUTO_GUIDE) && guide? && reachable?(now[0])
    RouteFinder.guide = RouteFinder.souls
  end

  def self.guide?; defined?(RouteFinder) && RouteFinder.respond_to?(:souls); end

  # Is the Route Finder already leading there?
  def self.guided?
    guide? && RouteFinder.guide && RouteFinder.guide[0] == :souls
  end
end

#==============================================================================
# ** The arrow and the line on the map
#==============================================================================
class LostSoulsMarker
  Z    = 61
  BLUE = [120, 200, 255]

  def initialize
    @frame = 0
    @bitmaps = {}
  end

  def update
    @frame += 1
    LostSouls.check_new if @frame % 10 == 1
    place = LostSouls.opt(:ENABLED) ? LostSouls.place : nil
    place = nil if $game_map.interpreter.running? || $game_message.busy? || LostSouls.guided?
    here  = place && place[0] == $game_map.map_id && LostSouls.reachable?(place[0])
    draw_arrow(here && LostSouls.opt(:SHOW_ARROW) ? place[1, 2] : nil)
    draw_line(place && LostSouls.opt(:SHOW_LINE) ? LostSouls.text : "")
  end

  # The short way round on maps that wrap at the edges.
  def offset(spot)
    dx, dy = spot[0] - $game_player.x, spot[1] - $game_player.y
    w, h = $game_map.width, $game_map.height
    dx -= w * (dx <=> 0) if $game_map.loop_horizontal? && dx.abs * 2 > w
    dy -= h * (dy <=> 0) if $game_map.loop_vertical?   && dy.abs * 2 > h
    [dx, dy]
  end

  def draw_arrow(spot)
    unless spot
      @arrow.visible = false if @arrow
      return
    end
    dx, dy = offset(spot)
    unless @arrow
      @arrow = Sprite.new
      @arrow.z = Z
    end
    sx = ($game_map.adjust_x($game_player.x) + dx) * 32 + 16
    sy = ($game_map.adjust_y($game_player.y) + dy) * 32
    dir = :down
    if sx < 0 || sx > Graphics.width || sy < 8 || sy > Graphics.height - 8
      dx = sx - Graphics.width / 2
      dy = sy - Graphics.height / 2
      dir = dx.abs * Graphics.height > dy.abs * Graphics.width ? (dx > 0 ? :right : :left) : (dy > 0 ? :down : :up)
    end
    b = @arrow.bitmap = arrow(dir)
    bob = [0, 3, 6, 3][(@frame / 8) % 4]
    ax = [[sx - b.width / 2, 8].max, Graphics.width - b.width - 8].min
    ay = [[sy - b.height - 6, 8].max, Graphics.height - b.height - 8].min
    case dir
    when :right then ax -= bob
    when :left  then ax += bob
    when :up    then ay += bob
    else             ay -= [bob, ay].min
    end
    @arrow.x, @arrow.y = ax.to_i, ay.to_i
    @arrow.visible = true
  end

  # A 28-pixel triangle with a dark edge, one picture per direction.
  def arrow(dir)
    @bitmaps[dir] ||= begin
      side = [:left, :right].include?(dir)
      b = side ? Bitmap.new(16, 28) : Bitmap.new(28, 16)
      out = [:down, :right].include?(dir)
      14.times do |i|   # wide end first
        n = out ? i : 15 - i
        row(b, side, n, i, 28 - i * 2, Color.new(0, 0, 0, 230))
        row(b, side, out ? n + 1 : n - 1, i, 28 - i * 2, Color.new(0, 0, 0, 230))
      end
      10.times { |i| row(b, side, out ? i + 2 : 13 - i, i + 4, 20 - i * 2, Color.new(*BLUE)) }
      b
    end
  end

  def row(b, side, n, at, len, color)
    side ? b.fill_rect(n, at, 1, len, color) : b.fill_rect(at, n, len, 1, color)
  end

  # Above the Route Finder's line, if there is one.
  def draw_line(text)
    return if text.empty? && @line.nil?
    unless @line
      @line = Sprite.new
      @line.z = Z
      @line.bitmap = Bitmap.new(Graphics.width - 12, 26)
      @line.x = 6
      @line.y = Graphics.height - (defined?(RouteFinder) ? 60 : 32)
    end
    @line.visible = !text.empty?
    return if text == @drawn || text.empty?
    @drawn = text
    b = @line.bitmap
    b.clear
    b.font.size = 20
    w = [b.text_size(text).width + 18, b.width].min
    b.fill_rect(0, 0, w, 26, Color.new(0, 0, 0, 150))
    b.font.color = Color.new(190, 225, 255)
    b.draw_text(8, 0, w - 16, 26, text)
  end

  def dispose
    @bitmaps.values.each { |b| b.dispose }
    @arrow.dispose if @arrow
    return unless @line
    @line.bitmap.dispose
    @line.dispose
  end
end

class Scene_Map < Scene_Base
  alias lostsouls_update update
  def update
    lostsouls_update
    return if scene_changing?
    @lostsouls_marker ||= LostSoulsMarker.new
    @lostsouls_marker.update
  end

  alias lostsouls_terminate terminate
  def terminate
    lostsouls_terminate
    @lostsouls_marker.dispose if @lostsouls_marker
    @lostsouls_marker = nil
  end
end
