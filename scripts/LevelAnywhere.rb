#==============================================================================
# ** Level Up Anywhere                      BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press U on the map to offer souls and level up from wherever you are,
#    without going back to Node or Mabel. Before you pay you see what it
#    costs, how your stats change and which skills you'd learn.
#
#  CONTROLS
#    Left/Right      1 level less/more
#    Up/Down         10 levels more/less
#    Enter           level up
#    Esc             close
#
#  GOOD TO KNOW
#    - Souls and levels are the same as in the game: every soul you offer
#      is one point towards the next level.
#    - You only pay what the levels cost. Souls you offered to Node towards
#      a level you didn't reach yet are counted.
#    - It works even if Node is dead, or won't talk to you because of your
#      SEN.
#    - In the Chaos Dungeon it raises the character you have there.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module LevelAnywhere
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  OPEN_KEY = 0x55   # U

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  HERO     = 14     # variable: which actor you are
  HEROES   = 1..11
  DUNGEON  = 676    # switch: you're the Chaos Dungeon's own character, actor 11

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # You, as the game's own level up picks you. nil when you're someone else.
  def self.hero
    id = $game_switches[DUNGEON] ? 11 : $game_variables[HERO]
    return nil unless HEROES.include?(id)
    $game_party.members.find { |a| a.id == id }
  end

  # Souls for the next n levels.
  def self.cost(actor, n)
    [actor.exp_for_level(actor.level + n) - actor.exp, 0].max
  end

  # The most levels you can pay for.
  def self.most(actor)
    n, left = 0, actor.max_level - actor.level
    n += 1 while n < left && cost(actor, n + 1) <= $game_party.gold
    n
  end

  # A copy of you, n levels higher.
  def self.preview(actor, n)
    copy = Marshal.load(Marshal.dump(actor))
    copy.change_exp(copy.exp + cost(actor, n), false) if n > 0
    copy
  end

  def self.level_up(actor, n)
    return false if n <= 0 || n > most(actor)
    souls = cost(actor, n)
    $game_party.lose_gold(souls)
    actor.change_exp(actor.exp + souls, false)
    true
  end

  def self.number(n); n.to_i.to_s.reverse.scan(/\d{1,3}/).join(",").reverse; end

  #--------------------------------------------------------------------------
  # * Hotkey (only while the game window is focused)
  #--------------------------------------------------------------------------
  GetAsyncKeyState    = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i')
  GetForegroundWindow = Win32API.new('user32', 'GetForegroundWindow', '', 'i')
  GAME_HWND = Win32API.new('user32', 'FindWindowA', 'pp', 'i').call('RGSS Player', 0)

  def self.poll_key
    down = (GetAsyncKeyState.call(OPEN_KEY) & 0x8000) != 0
    down &&= [0x10, 0x11, 0x12].all? { |k| (GetAsyncKeyState.call(k) & 0x8000) == 0 }   # not with Shift, Ctrl or Alt
    down &&= (GAME_HWND == 0 || GetForegroundWindow.call == GAME_HWND)
    @requested = true if down && !@was_down && SceneManager.scene.is_a?(Scene_Map)
    @was_down = down
  end

  def self.requested?;    @requested;         end
  def self.clear_request; @requested = false; end
end

#==============================================================================
# ** Windows
#==============================================================================
class Window_LevelAnywhere < Window_Base
  LINES = 13

  def initialize
    super(0, 0, 500, fitting_height(LINES))
    self.x = (Graphics.width - width) / 2
    self.y = (Graphics.height - height) / 2
  end

  def show(actor, n, done = false)
    contents.clear
    return message("You can't level up right now.") unless actor
    after = LevelAnywhere.preview(actor, n)
    souls = $game_party.gold
    line(0, "Level", actor.level, after.level)
    line(1, "Souls", souls, souls - LevelAnywhere.cost(actor, n))
    8.times { |i| line(i + 2, Vocab.param(i), actor.param(i), after.param(i)) }
    note(10, notice(actor, n, done), done ? power_up_color : normal_color)
    learned = (after.skills - actor.skills).map { |s| s.name }
    note(11, learned.empty? ? "" : "New: " + learned.join(", "), power_up_color)
    note(12, "Left/Right: 1  Up/Down: 10  Enter: level up", system_color)
  end

  def notice(actor, n, done)
    return "Level #{actor.level} reached." if done
    return "You're at the highest level." if actor.level >= actor.max_level
    return "Costs #{LevelAnywhere.number(LevelAnywhere.cost(actor, n))} souls." if n > 0
    "The next level costs #{LevelAnywhere.number(LevelAnywhere.cost(actor, 1))} souls."
  end

  def message(text)
    note(0, text, normal_color)
  end

  def line(row, label, now, after)
    y = row * line_height
    change_color(system_color)
    draw_text(4, y, 140, line_height, label)
    change_color(normal_color)
    draw_text(144, y, 126, line_height, LevelAnywhere.number(now), 2)
    return if now == after
    change_color(system_color)
    draw_text(274, y, 50, line_height, "→", 1)
    change_color(after > now ? power_up_color : normal_color)
    draw_text(324, y, 144, line_height, LevelAnywhere.number(after), 2)
    change_color(normal_color)
  end

  def note(row, text, color)
    change_color(color)
    draw_text(4, row * line_height, contents.width - 8, line_height, text)
    change_color(normal_color)
  end
end

class Scene_LevelAnywhere < Scene_MenuBase
  def start
    super
    @hero   = LevelAnywhere.hero
    @window = Window_LevelAnywhere.new
    choose(1)
  end

  def choose(n)
    @most = @hero ? LevelAnywhere.most(@hero) : 0
    @n    = [[n, 1].max, @most].min
    @window.show(@hero, @n)
  end

  def update
    super
    LevelAnywhere.clear_request
    if Input.trigger?(:B)
      Sound.play_cancel
      return_scene
    elsif Input.trigger?(:C)
      level_up
    elsif Input.repeat?(:RIGHT) then change(1)
    elsif Input.repeat?(:LEFT)  then change(-1)
    elsif Input.repeat?(:UP)    then change(10)
    elsif Input.repeat?(:DOWN)  then change(-10)
    end
  end

  def change(by)
    n = [[@n + by, 1].max, @most].min
    return if n == @n
    Sound.play_cursor
    choose(n)
  end

  def level_up
    return Sound.play_buzzer unless @hero && LevelAnywhere.level_up(@hero, @n)
    Sound.play_recovery
    @most = LevelAnywhere.most(@hero)
    @n    = 0
    @window.show(@hero, 0, true)
  end
end

#==============================================================================
# ** Hotkey
#==============================================================================
class << Input
  alias levelanywhere_update update
  def update
    levelanywhere_update
    LevelAnywhere.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias levelanywhere_update update
  def update
    levelanywhere_update
    levelanywhere_check_open
  end

  def levelanywhere_check_open
    return unless LevelAnywhere.requested?
    if scene_changing? || $game_map.interpreter.running? || $game_message.visible
      LevelAnywhere.clear_request
      return
    end
    return if $game_player.moving?
    LevelAnywhere.clear_request
    Sound.play_ok
    SceneManager.call(Scene_LevelAnywhere)
  end
end
