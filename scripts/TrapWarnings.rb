#==============================================================================
# ** Trap Warnings                          BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Marks what can kill or hurt you on the map when you get close:
#      red     deadly drops and pendulums, which kill you at once
#      orange  other traps: blades, and hidden ones in the floor
#    Marks on moving traps move along with them.
#
#  GOOD TO KNOW
#    - Drops aren't marked while you wear the Cheshire Cat's Ring, because
#      you survive them with it.
#    - Books in the Chaos Dungeon are only marked once they attack you.
#    - Enemies, and floors that burn or poison you, aren't marked.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module TrapWarnings
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED    = true   # false = no marks
  SHOW_DROPS = true   # deadly drops
  SHOW_TRAPS = true   # pendulums, blades and hidden traps
  DISTANCE   = 5      # how close you have to be, in steps

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  DEATH    = 53            # common event: you die on the map
  HURT     = [56, 282]     # common events: did that trap kill you?
  PENDULUM = 94            # switch: a pendulum has hit you
  CAT_RING = 101           # armor: you survive drops

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # What a page of an event does to you when you touch it: :drop, :deadly,
  # :trap or nil.
  def self.kind(list, trigger)
    return nil unless list && [1, 2].include?(trigger)
    # A choice or a fight first: that's a person, not a trap.
    return nil if list.any? { |c| c.code == 102 || c.code == 301 }
    list.each do |c|
      case c.code
      when 117
        return :drop if c.parameters[0] == DEATH
        return :trap if HURT.include?(c.parameters[0])
      when 121
        return :deadly if (c.parameters[0]..c.parameters[1]).include?(PENDULUM) && c.parameters[2] == 0
      when 311
        return :trap if c.parameters[2] == 1
      end
    end
    nil
  end

  # The traps on this map as they are now: [[event, kind], ...]
  def self.all
    $game_map.events.values.map { |ev| [ev, kind_of(ev)] }.select { |_, kind| kind && show?(kind) }
  end

  # Reading a page's commands once is enough.
  def self.kind_of(ev)
    @known = {} if @known.nil? || @map != $game_map.map_id
    @map = $game_map.map_id
    list = ev.list
    seen = @known[ev.id]
    return seen[1] if seen && seen[0].equal?(list)
    (@known[ev.id] = [list, kind(list, ev.trigger)])[1]
  end

  def self.show?(kind)
    return opt(:SHOW_TRAPS) unless kind == :drop
    opt(:SHOW_DROPS) && !cat_ring?
  end

  def self.cat_ring?
    $game_party.members.any? { |a| a.equips.include?($data_armors[CAT_RING]) }
  end

  # Steps from you, the short way round on maps that loop.
  def self.steps(ev)
    dx, dy = (ev.x - $game_player.x).abs, (ev.y - $game_player.y).abs
    dx = [dx, $game_map.width - dx].min  if $game_map.loop_horizontal?
    dy = [dy, $game_map.height - dy].min if $game_map.loop_vertical?
    [dx, dy].max
  end
end

#==============================================================================
# ** TrapMarks - the marks on the map
#==============================================================================
class TrapMarks
  Z       = 59    # over the map and its darkness, under the arrows of other mods
  RECHECK = 10    # frames between looks at which traps there are
  COLORS  = { :drop => [255, 50, 40], :deadly => [255, 50, 40], :trap => [255, 160, 40] }

  def initialize
    @marks   = []
    @bitmaps = {}
    @frame   = 0
    @traps   = []
  end

  def update
    @traps = TrapWarnings.opt(:ENABLED) ? TrapWarnings.all : [] if @frame % RECHECK == 0 || @map_id != $game_map.map_id
    @map_id = $game_map.map_id
    @frame += 1
    n = 0
    unless @traps.empty? || $game_map.interpreter.running? || $game_message.busy?
      near = TrapWarnings.opt(:DISTANCE)
      glow = 150 + (@frame % 60 - 30).abs * 3
      @traps.each do |ev, kind|
        next if TrapWarnings.steps(ev) > near
        s = (@marks[n] ||= new_mark)
        s.bitmap  = picture(kind)
        s.x       = ev.screen_x - 16
        s.y       = ev.screen_y + ev.shift_y - 32
        s.opacity = glow
        s.visible = true
        n += 1
      end
    end
    (n...@marks.size).each { |i| @marks[i].visible = false }
  end

  def new_mark
    s = Sprite.new
    s.z = Z
    s
  end

  # A tinted square with a frame and an exclamation mark.
  def picture(kind)
    @bitmaps[kind] ||= begin
      b = Bitmap.new(32, 32)
      r, g, bl = COLORS[kind]
      b.fill_rect(1, 1, 30, 30, Color.new(0, 0, 0, 200))
      b.fill_rect(2, 2, 28, 28, Color.new(r, g, bl, 230))
      b.clear_rect(4, 4, 24, 24)
      b.fill_rect(4, 4, 24, 24, Color.new(r, g, bl, 90))
      b.fill_rect(13, 7, 6, 12, Color.new(0, 0, 0, 200))
      b.fill_rect(14, 8, 4, 10, Color.new(255, 255, 255))
      b.fill_rect(13, 20, 6, 6, Color.new(0, 0, 0, 200))
      b.fill_rect(14, 21, 4, 4, Color.new(255, 255, 255))
      b
    end
  end

  def dispose
    @marks.each { |s| s.dispose }
    @bitmaps.values.each { |b| b.dispose }
  end
end

class Scene_Map < Scene_Base
  alias trapwarnings_update update
  def update
    trapwarnings_update
    return if scene_changing?
    @trap_marks ||= TrapMarks.new
    @trap_marks.update
  end

  alias trapwarnings_terminate terminate
  def terminate
    trapwarnings_terminate
    @trap_marks.dispose if @trap_marks
    @trap_marks = nil
  end
end
