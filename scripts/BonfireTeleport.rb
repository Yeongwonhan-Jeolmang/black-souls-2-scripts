#==============================================================================
# ** Bonfire Teleport                         BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press F11 on the map to open a list of the bonfires you've lit and
#    travel straight to one, without walking to a bonfire first.
#
#    The list is the game's own: a bonfire only shows up if "Warp" at a
#    bonfire would offer it. Travelling takes you to the same spot and runs
#    the same events afterwards, so story steps tied to a warp still happen.
#
#    The first line, "Rest here", heals your party, cures them and refills
#    your flasks wherever you are.
#
#  GOOD TO KNOW
#    - The bonfire you travel to becomes your respawn point, as with the
#      game's own warp.
#    - Travelling itself doesn't heal you or refill your flasks. "Rest
#      here" does, without changing your respawn point. It doesn't bring
#      enemies back either.
#
#    It won't open during cutscenes, events or messages, or when the game
#    has the menu disabled. Where Homeward Bonedust doesn't work, inside the
#    Chaos Dungeon, in the prologue, the endings, the routes whose bonfires
#    have no Warp and a few scripted rooms, you can rest but not travel, so
#    it can't break you out of them.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module BonfireTeleport
  #============================================================================
  # SETTINGS  (the Mod Menu can also change ALLOW_REST in-game)
  #============================================================================

  OPEN_KEY   = 0x7A  # key that opens the list (Windows key code); 0x7A = F11
  ALLOW_REST = true  # show "Rest here" at the top of the list

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Switches with which Homeward Bonedust doesn't work either:
  #   518 裏アリス   675 ダンジョン進行中 (a run through the Chaos Dungeon)
  BLOCK_SWITCHES = [518, 675]

  # Areas it stays closed in, with every map filed under them:
  #   7 the prologue and the endings
  #   48 the attic, and the dream behind it   49 Little Girl's Nightmare
  #   204-306 the floors of the Chaos Dungeon   262 its bosses   280 a test
  #   map   407 Ashes Reignited
  #   363, 369-372 the last way through Winterbell   378 the Liddell house
  BLOCK_AREAS = [7, 48, 49, 204, 205, 206, 237, 248, 281, 293, 306, 262, 280, 407, 363, 369, 370, 371, 372, 378]
  # Single maps: debug room, Room of Reminiscence, the hotel.
  BLOCK_MAPS  = [29, 100, 112, 199]

  # Flask item => the variable with how many a bonfire gives you.
  FLASKS = { 1 => 1, 2 => 2 }

  # Settings come from the Mod Menu when it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # number: its place in the game's own list
  Destination = Struct.new(:name, :map_id, :x, :y, :direction, :number)

  #--------------------------------------------------------------------------
  # * Lit bonfires, in the game's own order (script "篝火移動")
  #   MOVE_LIST: [[name, shown with, can be picked with, gone with],
  #               [map, x, y, direction]]   with = the number of a switch
  #--------------------------------------------------------------------------
  def self.destinations
    list = []
    KURE::ShortMove::MOVE_LIST.each_with_index do |((name, shown, usable, gone), place), i|
      next if gone  != 0 && $game_switches[gone]
      next if shown != 0 && !$game_switches[shown]
      next if usable != 0 && !$game_switches[usable]
      list << Destination.new(name, *(place + [i]))
    end
    list
  end

  #--------------------------------------------------------------------------
  # * When it's safe to open
  #--------------------------------------------------------------------------
  def self.busy?
    $game_map.interpreter.running? || $game_message.busy? || $game_system.menu_disabled
  end

  # No travelling from here.
  def self.blocked?
    return true if busy?
    return true if BLOCK_SWITCHES.any? { |id| $game_switches[id] }
    blocked_map?($game_map.map_id)
  end

  def self.blocked_map?(map_id)
    return true if BLOCK_MAPS.include?(map_id)
    20.times do                               # up through the map list
      return true if BLOCK_AREAS.include?(map_id)
      info = $data_mapinfos[map_id]
      return false unless info && info.parent_id > 0
      map_id = info.parent_id
    end
    false
  end

  def self.rest?
    !busy? && opt(:ALLOW_REST)
  end

  # What the list shows here and now, or nil when there's nothing to open.
  def self.choices
    list = blocked? ? [] : destinations
    list.empty? && !rest? ? nil : list
  end

  #--------------------------------------------------------------------------
  # * Rest: heal and cure everyone, refill flasks (never takes any away)
  #--------------------------------------------------------------------------
  def self.rest
    $game_party.members.each { |actor| actor.recover_all }
    FLASKS.each do |id, var|
      missing = $game_variables[var] - $game_party.item_number($data_items[id])
      $game_party.gain_item($data_items[id], missing) if missing > 0
    end
    RPG::SE.new("Fire6", 80, 70).play     # the bonfire's sound
  end

  #--------------------------------------------------------------------------
  # * Travel
  #--------------------------------------------------------------------------
  def self.travel(dest)
    $game_map.interpreter.setup(travel_commands(dest), 0)
  end

  def self.command(code, *parameters)
    RPG::EventCommand.new(code, 0, parameters)
  end

  # What resting at a bonfire and Homeward Bonedust also do, then the warp
  # and what the game runs after it. Switch values: 0 = ON, 1 = OFF.
  def self.travel_commands(dest)
    list = [command(251),                     # stop sound effects
            command(121, 99, 99, 1),          # 時間停止: time stop over
            command(121, 206, 206, 1),        # シーシャ話す
            command(121, 428, 428, 1),        # 列車乗る: off the train
            command(121, 72, 72, 1),          # 見えざる使用中: Unseen Pepper wears off
            command(221),                     # fade out
            command(117, 6),                  # enemies back, invaders gone
            command(201, 0, dest.map_id, dest.x, dest.y, dest.direction, 2)]
    list += KURE::ShortMove::CALL_COMMON[dest.number].map { |id| command(117, id) }   # respawn point, weather...
    list << command(117, 46)                  # walking speed
    list << command(117, 34)                  # story steps that wait for a bonfire
    list << command(124, 1)                   # no timer
    list << command(132, RPG::BGM.new("戦闘", 100, 100))   # battle music back to normal
    list << command(121, 7, 7, 1)             # the map's music plays again
    list << command(222)                      # fade in
    list << command(0)
  end

  #--------------------------------------------------------------------------
  # * Hotkey (only while the game window is focused)
  #--------------------------------------------------------------------------
  GetAsyncKeyState    = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i')
  GetForegroundWindow = Win32API.new('user32', 'GetForegroundWindow', '', 'i')
  GAME_HWND = Win32API.new('user32', 'FindWindowA', 'pp', 'i').call('RGSS Player', 0)

  def self.poll_key
    down = (GetAsyncKeyState.call(OPEN_KEY) & 0x8000) != 0
    down &&= (GetAsyncKeyState.call(0x10) & 0x8000) == 0   # Shift+key belongs to another mod
    down &&= (GAME_HWND == 0 || GetForegroundWindow.call == GAME_HWND)
    @requested = true if down && !@was_down && SceneManager.scene.is_a?(Scene_Map)   # only on the map, so a press elsewhere isn't saved up for later
    @was_down = down
  end

  def self.requested?;    @requested;         end
  def self.clear_request; @requested = false; end
end

#==============================================================================
# ** Window_BonfireList
#==============================================================================
class Window_BonfireList < Window_Command
  def initialize(destinations)
    @destinations = destinations
    super(0, 0)
    self.x = (Graphics.width - width) / 2
    self.y = (Graphics.height - height) / 2 + 24
  end

  def window_width
    360
  end

  def window_height
    rows = (Graphics.height - 120 - standard_padding * 2) / line_height   # whole rows only
    fitting_height([[@destinations.size + (BonfireTeleport.rest? ? 1 : 0), rows].min, 1].max)
  end

  def make_command_list
    add_command("Rest here", :rest) if BonfireTeleport.rest?
    @destinations.each do |d|
      here = (d.map_id == $game_map.map_id) ? "  (here)" : ""
      add_command(d.name + here, :travel, true, d)
    end
  end
end

#==============================================================================
# ** Scene_BonfireTeleport
#==============================================================================
class Scene_BonfireTeleport < Scene_MenuBase
  def prepare(destinations)
    @destinations = destinations
  end

  def start
    super
    @help_window = Window_Help.new(1)
    @help_window.viewport = @viewport
    @help_window.set_text(@destinations.empty? ? "No bonfire to travel to right now" : "Travel to a bonfire (#{@destinations.size} lit)")
    @list_window = Window_BonfireList.new(@destinations)
    @list_window.viewport = @viewport
    @list_window.set_handler(:travel, method(:on_travel))
    @list_window.set_handler(:rest,   method(:on_rest))
    @list_window.set_handler(:cancel, method(:return_scene))
  end

  def on_rest
    BonfireTeleport.rest
    @help_window.set_text("Rested: healed, and flasks refilled")
    @list_window.activate
  end

  def on_travel
    BonfireTeleport.travel(@list_window.current_ext)
    return_scene
  end
end

#==============================================================================
# ** Hooks
#==============================================================================
class << Input
  alias bonfiretp_input_update update
  def update
    bonfiretp_input_update
    BonfireTeleport.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias bonfiretp_update update
  def update
    bonfiretp_update
    bonfiretp_check_open
  end

  def bonfiretp_check_open
    return unless BonfireTeleport.requested?
    return BonfireTeleport.clear_request if scene_changing?
    return if $game_player.moving?    # wait until the step finishes
    BonfireTeleport.clear_request
    destinations = BonfireTeleport.choices
    unless destinations
      Sound.play_buzzer
      return
    end
    Sound.play_ok
    SceneManager.call(Scene_BonfireTeleport)
    SceneManager.scene.prepare(destinations)
  end
end
