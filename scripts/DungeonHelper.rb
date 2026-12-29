#==============================================================================
# ** Chaos Dungeon Helper                     BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    In the Chaos Dungeon, a box at the top left shows
#      - your floor, the depth, and how much stronger that makes enemies
#      - whether the next floor can get harder, and how likely that is
#      - who or what is on this floor: the merchant, a book, Mimics...
#      - how many chests are left
#      - the way to the lever, and once it's pulled, to the door. It also
#        says when a boss is behind the door.
#
#    You can also stop the depth from rising, or make it rise as soon as it
#    can (DEPTH, or the Mod Menu).
#
#  GOOD TO KNOW
#    - The depth can rise from floor 10, 30, 50 and so on, 1 time in 5. It
#      goes up by one at a time, and stays until you leave.
#    - The Chest Finder mod shows where the chests are. Its own counter is
#      left out here, because it would sit behind the game's floor display.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module DungeonHelper
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED   = true      # false = no box
  SHOW_HERE = true      # who's on this floor
  SHOW_WAY  = true      # the way to the lever and the door
  DEPTH     = :normal   # :normal, :never (it doesn't rise) or :always (as soon as it can)

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  RUNNING, LAST_DEPTH = 675, 860      # switches: on a run; the depths after 9 are open
  DEPTH_VAR, FLOOR, POWER = 117, 119, 60   # variables
  ROLL     = 283      # common event: does the depth rise?
  OPEN     = 664      # switch: the lever is pulled
  BOSS     = 677      # switch: a boss is behind the door
  LEVER, NEXT = 277, 276              # common events of the lever and the door
  CHESTS   = 665..670 # switches: this chest is here
  MAX_POWER = 19
  # From which floor the depth can rise, for depth 0, 1, 2...; after that 200.
  FLOORS = [10, 30, 50, 70, 90, 110, 130, 150, 170]
  # Who's there while this switch is on.
  HERE = { 673 => "merchant", 674 => "strange book", 671 => "Sylvie", 672 => "Bruno", 679 => "squirrel",
           662 => "Ravenous Mimic", 661 => "Bell Woman", 663 => "Nightmare Spirit" }

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  def self.on?;    opt(:ENABLED) && $game_switches[RUNNING] && $game_variables[FLOOR] > 0; end
  def self.floor;  $game_variables[FLOOR];     end
  def self.depth;  $game_variables[DEPTH_VAR]; end

  # What the game multiplies the enemies' stats by.
  def self.strength
    n = (Hi_ru_Difficulty::DIFFICULTY_SETTING[0][$game_variables[POWER]] || 1.0).to_f
    n == n.to_i ? n.to_i.to_s : n.to_s
  rescue NameError
    "1"
  end

  # [first floor it can rise on, 1 time in how many], or nil if it's over.
  def self.rise
    return nil if $game_variables[POWER] >= MAX_POWER
    return [FLOORS[depth], 5] if FLOORS[depth]
    return nil unless $game_switches[LAST_DEPTH] && depth <= 18
    [200, depth == 9 ? 5 : 20 + (depth - 10) * 5]
  end

  # [text, warning?]
  def self.rise_line
    from, odds = rise
    return ["It can't get any harder.", false] unless from
    return ["Kept from getting harder.", false] if opt(:DEPTH) == :never
    return ["Can get harder from floor #{from} on.", false] if floor + 1 < from
    return ["The next floor is harder!", true] if opt(:DEPTH) == :always
    ["The next floor can be harder: 1 in #{odds}.", true]
  end

  def self.page_calls(page, id); page.list.any? { |c| c.code == 117 && c.parameters[0] == id }; end
  def self.pages(ev); ev.instance_variable_get(:@event).pages; end

  # The events on this floor whose page is there because of these switches.
  def self.here
    found = $game_map.events.values.map do |ev|
      page = ev.instance_variable_get(:@page) or next
      c = page.condition
      HERE[c.switch1_id] if c.switch1_valid && $game_switches[c.switch1_id]
    end
    found.compact.uniq
  end

  # Chests on this floor you haven't opened. An opened one shows another page.
  def self.chests
    $game_map.events.values.count do |ev|
      page = ev.instance_variable_get(:@page)
      page && page.condition.switch1_valid && CHESTS.include?(page.condition.switch1_id)
    end
  end

  def self.goal
    open = $game_switches[OPEN]
    ev = $game_map.events.values.find { |e| pages(e).any? { |q| page_calls(q, open ? NEXT : LEVER) && (!open || [q.condition.switch1_id, q.condition.switch2_id].include?(OPEN)) } }
    ev && [open ? ($game_switches[BOSS] ? "Boss door" : "Door") : "Lever", ev]
  end

  def self.way
    name, ev = goal
    return nil unless name
    dx, dy = ev.x - $game_player.x, ev.y - $game_player.y
    parts = []
    parts << "#{dx.abs} #{dx > 0 ? 'right' : 'left'}" if dx != 0
    parts << "#{dy.abs} #{dy > 0 ? 'down' : 'up'}"    if dy != 0
    "#{name}: #{parts.empty? ? 'here' : parts.join(', ')}"
  end

  # Everything the box says: [[text, colour], ...]
  def self.lines
    text, warn = rise_line
    l = [["Floor #{floor}   Depth #{depth}   Enemies x#{strength}", :plain], [text, warn ? :warn : :plain]]
    who = opt(:SHOW_HERE) ? here : []
    l << ["Here: #{who.join(', ')}", :good] unless who.empty?
    left = opt(:SHOW_HERE) ? chests : 0
    l << ["#{left} chest#{'s' if left != 1} left", :good] if left > 0
    path = opt(:SHOW_WAY) ? way : nil
    l << [path, path =~ /\ABoss/ ? :warn : :plain] if path
    l
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Control Variables: the dungeon's roll for a new depth
  #--------------------------------------------------------------------------
  alias dungeonhelper_command_122 command_122
  def command_122
    dungeonhelper_command_122
    how = DungeonHelper.opt(:DEPTH)
    return if how == :normal || @params[3] != 2
    roll = $data_common_events[DungeonHelper::ROLL]
    $game_variables[@params[0]] = how == :always ? 1 : 2 if roll && roll.list.equal?(@list)
  end
end

#==============================================================================
# ** DungeonBox - at the top left of the map
#==============================================================================
class DungeonBox
  Z, ROW = 63, 22
  COLORS = { :plain => [255, 255, 255], :warn => [255, 180, 80], :good => [150, 225, 255] }

  def initialize; @frame = 0; end

  def update
    @frame += 1
    show = DungeonHelper.on? && !$game_map.interpreter.running? && !$game_message.busy?
    @sprite.visible = show if @sprite
    return unless show
    return unless @lines.nil? || @frame % 10 == 0
    now = DungeonHelper.lines
    return if now == @lines
    @lines = now
    draw
  end

  def draw
    unless @sprite
      @sprite = Sprite.new
      @sprite.z = Z
      @sprite.x = @sprite.y = 6
      @sprite.bitmap = Bitmap.new(470, ROW * 5 + 6)
    end
    b = @sprite.bitmap
    b.clear
    b.font.size = 18
    w = [@lines.map { |t, _| b.text_size(t).width }.max + 18, b.width].min
    b.fill_rect(0, 0, w, @lines.size * ROW + 6, Color.new(0, 0, 0, 150))
    @lines.each_with_index do |(text, color), i|
      b.font.color = Color.new(*COLORS[color])
      b.draw_text(8, 3 + i * ROW, w - 16, ROW, text)
    end
  end

  def dispose
    return unless @sprite
    @sprite.bitmap.dispose
    @sprite.dispose
  end
end

class Scene_Map < Scene_Base
  alias dungeonhelper_update update
  def update
    dungeonhelper_update
    return if scene_changing?
    @dungeon_box ||= DungeonBox.new
    @dungeon_box.update
  end

  alias dungeonhelper_terminate terminate
  def terminate
    dungeonhelper_terminate
    @dungeon_box.dispose if @dungeon_box
    @dungeon_box = nil
  end
end
