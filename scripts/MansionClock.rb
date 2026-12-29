#==============================================================================
# ** Mansion Clock                            BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    In the Liddell house time only passes when you do something. This shows
#    the day, whether it's day or night, how many steps are left until that
#    changes, and which rooms have something you haven't read yet.
#
#  GOOD TO KNOW
#    - After 12 steps the day turns into night, or the night into the next
#      day. Most things take 1 step. Looking around in your own room takes 3.
#    - "New" is about what you've seen since this was installed, in this
#      save. It changes with the time of day.
#    - The daughters' bedrooms aren't in the list.
#    - The clock is gone once the house's story starts to end.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module MansionClock
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED  = true   # false = no clock
  SHOW_NEW = true   # the rooms with something new

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  STARTED, DAYTIME, NIGHT = 947, 956, 957   # switches
  OVER   = [981, 982]                        # switches: the house's story ends
  DAY, TIME, STEPS = 892, 893, 12            # variables, and when they turn
  HOUSE  = 378..388                          # maps
  # Switch while you're there, and what the choices to go somewhere say.
  ROOMS  = { 948 => "1st Floor Corridor", 950 => "Living Room", 951 => "Vestibule",
             949 => "2nd Floor Corridor", 952 => "My Room" }
  PLACES = 948..955
  EVENTS = [354, 355]    # common events: what you can do; what happens by itself
  DOORS  = ["Eldest Daughter's Room", "Second Daughter's Room", "Third Daughter's Room"] + ROOMS.values

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  def self.on?
    opt(:ENABLED) && HOUSE.include?($game_map.map_id) && ($game_switches[DAYTIME] || $game_switches[NIGHT]) &&
      OVER.none? { |id| $game_switches[id] }
  end

  def self.left; [STEPS - $game_variables[TIME], 0].max; end

  def self.time_line
    n = left
    "Day #{$game_variables[DAY]}, #{$game_switches[DAYTIME] ? 'daytime' : 'night'}: #{n} step#{'s' if n != 1} until #{$game_switches[DAYTIME] ? 'night' : 'morning'}"
  end

  #--------------------------------------------------------------------------
  # * What you've read, kept in the save: { [common event, command] => true }
  #--------------------------------------------------------------------------
  def self.seen
    $game_system.instance_variable_get(:@mansion_seen) || $game_system.instance_variable_set(:@mansion_seen, {})
  end

  def self.read(list, index)
    id = EVENTS.find { |e| $data_common_events[e] && $data_common_events[e].list.equal?(list) }
    seen[[id, index]] = true if id
  end

  # The rooms with something new now, in the order of ROOMS.
  def self.fresh
    key = [$game_map.map_id, $game_variables[DAY], $game_variables[TIME], seen.size] + (940..1000).map { |i| $game_switches[i] }
    return @fresh if @fresh_key == key
    @fresh_key = key
    @fresh = ROOMS.select { |place, _| new_in?(place) }.map { |_, name| name }
  end

  def self.new_in?(place)
    EVENTS.any? do |id|
      walk = Walk.new(id, place)
      walk.run($data_common_events[id].list, 0, -1)
      walk.texts.any? { |t| !seen[t] }
    end
  end

  def self.lines
    l = [time_line]
    return l unless opt(:SHOW_NEW)
    rooms = fresh
    l << (rooms.empty? ? "Nothing new right now" : "New: #{rooms.join(', ')}")
  end

  #==========================================================================
  # * Walk: which texts could you get to in this room now? Goes through every
  #   answer without doing anything.
  #==========================================================================
  class Walk
    attr_reader :texts

    def initialize(id, place)
      @id, @place, @steps, @texts = id, place, 0, []
      @sw = {}
      PLACES.each { |s| @sw[s] = s == place }
    end

    def switch(id); @sw.key?(id) ? @sw[id] : $game_switches[id]; end

    # Returns :stop when nothing after this belongs to it.
    def run(list, i, base)
      while i < list.size
        c = list[i]
        return nil if base >= 0 && c.indent <= base
        return :stop if (@steps += 1) > 20_000
        p = c.parameters
        case c.code
        when 101 then @texts << [@id, i]
        when 102 then i = answers(list, i)
        when 111 then i = ahead(list, i, [411, 412]) unless true?(p, list, i)
        when 411 then i = ahead(list, i, [412])
        when 115 then return :stop
        when 117 then return :scene if scene?(p[0])
        when 121 then (p[0]..p[1]).each { |s| @sw[s] = p[2] == 0 unless PLACES.include?(s) }
        end
        i += 1
      end
      nil
    end

    # Each answer by itself, except the ones that go to another room. An
    # answer that leads to a scene doesn't count.
    def answers(list, i)
      done = ahead(list, i, [404])
      (i + 1...done).each do |n|
        next unless list[n].code == 402 && list[n].indent == list[i].indent && !DOORS.include?(list[n].parameters[1])
        before, own = @texts.dup, @sw.dup
        @texts = before if run(list, n + 1, list[n].indent) == :scene
        @sw = own
      end
      done
    end

    def scene?(id); $data_common_events[id] && $data_common_events[id].name.start_with?("シーン"); end

    def ahead(list, i, codes)
      (i + 1...list.size).find { |n| list[n].indent == list[i].indent && codes.include?(list[n].code) } || list.size
    end

    def true?(p, list, i)
      return switch(p[1]) == (p[2] == 0) if p[0] == 0
      return false if p[0] == 12      # a script: don't run it just to look
      ask = Game_Interpreter.new
      { :@map_id => $game_map.map_id, :@event_id => 0, :@list => [list[i], list[-1]], :@index => 0,
        :@indent => list[i].indent, :@params => p }.each { |n, v| ask.instance_variable_set(n, v) }
      ask.command_111
      ask.instance_variable_get(:@branch)[list[i].indent] ? true : false
    end
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Show Text: you've read it
  #--------------------------------------------------------------------------
  alias mansionclock_command_101 command_101
  def command_101
    MansionClock.read(@list, @index) if MansionClock::HOUSE.include?($game_map.map_id)
    mansionclock_command_101
  end
end

#==============================================================================
# ** MansionClockBox - at the top of the screen, also during choices
#==============================================================================
class MansionClockBox
  Z, ROW = 300, 24

  def initialize; @frame = 0; end

  def update
    @frame += 1
    show = MansionClock.on? && $game_map.screen.brightness == 255
    @sprite.visible = show if @sprite
    return unless show && (@lines.nil? || @frame % 10 == 0)
    now = MansionClock.lines
    return if now == @lines
    @lines = now
    draw
  end

  def draw
    unless @sprite
      @sprite = Sprite.new
      @sprite.z = Z
      @sprite.x = @sprite.y = 6
      @sprite.bitmap = Bitmap.new(Graphics.width - 12, ROW * 2 + 6)
    end
    b = @sprite.bitmap
    b.clear
    size = 18
    begin
      b.font.size = size
      w = @lines.map { |t| b.text_size(t).width }.max + 18
      size -= 1
    end while w > b.width && size > 12
    b.fill_rect(0, 0, [w, b.width].min, @lines.size * ROW + 6, Color.new(0, 0, 0, 170))
    @lines.each_with_index do |text, i|
      b.font.color = i == 0 ? Color.new(255, 255, 255) : Color.new(255, 215, 120)
      b.draw_text(8, 3 + i * ROW, [w, b.width].min - 16, ROW, text)
    end
  end

  def dispose
    return unless @sprite
    @sprite.bitmap.dispose
    @sprite.dispose
  end
end

class Scene_Map < Scene_Base
  alias mansionclock_update update
  def update
    mansionclock_update
    return if scene_changing?
    @mansion_clock ||= MansionClockBox.new
    @mansion_clock.update
  end

  alias mansionclock_terminate terminate
  def terminate
    mansionclock_terminate
    @mansion_clock.dispose if @mansion_clock
    @mansion_clock = nil
  end
end
