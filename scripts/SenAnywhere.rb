#==============================================================================
# ** SEN Anywhere                             BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press E on the map to raise your SEN from wherever you are. It uses
#    Prescription Drugs, 30 SEN each: first the ones you have, then new ones
#    at the shop's price of 1,000 souls.
#
#    If you own the Gear of Madness, you can also set your SEN to 100 or 0
#    here, for free, as with the item itself.
#
#  GOOD TO KNOW
#    - To buy, you must have been to one of the shops that sell the drugs:
#      the doll in the Mental Ward or the Old Sheep. It counts once you've
#      opened the shop with this installed.
#    - Buying stops when both of them are gone. Set WITHOUT_SELLER to true to
#      always be able to buy.
#    - A drug adds 30 even if that takes you above 100, as in the game.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module SenAnywhere
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  OPEN_KEY       = 0x45    # E
  WITHOUT_SELLER = false   # true = buy without having met a seller, or when they're gone

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  SEN     = 38    # variable
  DRUG    = 62    # Prescription Drugs
  RAISES  = 30
  FULL    = 100
  GEAR    = 88    # Gear of Madness
  SELLERS = [[12, 7], [111, 15]]   # [map, event]: the doll, the Old Sheep
  # Switches the game sets together with SEN: on at this much or less.
  STAGES  = { 14 => 0, 15 => 30, 16 => 70 }

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  def self.sen;   $game_variables[SEN];                          end
  def self.owned; $game_party.item_number($data_items[DRUG]);    end
  def self.price; $data_items[DRUG].price;                       end
  def self.gear?; $game_party.has_item?($data_items[GEAR]);      end

  def self.sen=(n)
    $game_variables[SEN] = n
    STAGES.each { |switch, most| $game_switches[switch] = n <= most }
  end

  #--------------------------------------------------------------------------
  # * Sellers
  #--------------------------------------------------------------------------
  def self.met?;  $game_system.instance_variable_get(:@senanywhere_met); end
  def self.meet;  $game_system.instance_variable_set(:@senanywhere_met, true); end

  def self.sells?(list)
    list.any? { |c| [302, 605].include?(c.code) && c.parameters[0] == 0 && c.parameters[1] == DRUG }
  end

  # Is one of them still there? The page an event shows is worked out by the
  # game.
  def self.seller?
    SELLERS.any? do |map, id|
      ev = Game_Event.allocate
      ev.instance_variable_set(:@map_id, map)
      ev.instance_variable_set(:@event, load_data(sprintf("Data/Map%03d.rvdata2", map)).events[id])
      ev.instance_variable_set(:@id, id)
      page = ev.find_proper_page
      page && sells?(page.list)
    end
  end

  # Why you can't buy any, or nil.
  def self.no_shop
    return nil if opt(:WITHOUT_SELLER)
    return "You haven't been to a shop with drugs." unless met?
    @seller ? nil : "Nobody sells drugs anymore."
  end

  # Looked up once each time the screen opens.
  def self.look; @seller = seller?; end

  #--------------------------------------------------------------------------
  # * Taking them
  #--------------------------------------------------------------------------
  # How many you could take now, and what n of them cost.
  def self.most;    owned + (no_shop ? 0 : $game_party.gold / price); end
  def self.cost(n); [n - owned, 0].max * price; end

  # How many it takes to get to 100.
  def self.to_full; [(FULL - sen + RAISES - 1) / RAISES, 0].max; end

  # Why nothing can be done, or nil.
  def self.problem
    return "Your SEN is full." if sen >= FULL
    return nil if most > 0
    no_shop || "You need #{number(price)} souls for one."
  end

  def self.take(n)
    n = [n, most].min
    return false if n <= 0 || sen >= FULL
    $game_party.lose_gold(cost(n))
    $game_party.lose_item($data_items[DRUG], [n, owned].min)
    self.sen += n * RAISES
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

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Shop Processing: remember that you've been to a seller
  #--------------------------------------------------------------------------
  alias senanywhere_command_302 command_302
  def command_302
    SenAnywhere.meet if SenAnywhere::SELLERS.include?([@map_id, @event_id])
    senanywhere_command_302
  end
end

#==============================================================================
# ** Windows
#==============================================================================
class Window_SenInfo < Window_Base
  def initialize(x, y, width)
    super(x, y, width, fitting_height(4))
    refresh
  end

  def refresh
    contents.clear
    sen = SenAnywhere.sen
    [["SEN", sen], ["Prescription Drugs", SenAnywhere.owned], ["Souls", SenAnywhere.number($game_party.gold)]].each_with_index do |(label, value), i|
      change_color(system_color)
      draw_text(4, i * line_height, 240, line_height, label)
      # The game's own colours for how much you have.
      change_color(i > 0 ? normal_color : text_color(sen > 70 ? 3 : sen > 30 ? 6 : sen > 1 ? 14 : 2))
      draw_text(4, i * line_height, contents.width - 8, line_height, value.to_s, 2)
    end
    change_color(knockout_color)
    draw_text(4, 3 * line_height, contents.width - 8, line_height, SenAnywhere.problem.to_s)
    change_color(normal_color)
  end
end

class Window_SenCommand < Window_Command
  def window_width; 460; end

  def make_command_list
    can = SenAnywhere.problem.nil?
    add_command(label("Take one", 1), :one, can)
    n = SenAnywhere.to_full
    add_command(n > 1 ? label("Take #{n}", n) : "Take more", :all, can && n > 1 && SenAnywhere.most >= n)
    if SenAnywhere.gear?
      add_command("Gear of Madness: set SEN to 100", :high, SenAnywhere.sen != 100)
      add_command("Gear of Madness: set SEN to 0",   :low,  SenAnywhere.sen != 0)
    end
    add_command("Close", :cancel)
  end

  def label(text, n)
    cost = SenAnywhere.cost(n)
    "#{text}: +#{n * SenAnywhere::RAISES} SEN#{cost > 0 ? " for #{SenAnywhere.number(cost)} souls" : ''}"
  end
end

class Scene_SenAnywhere < Scene_MenuBase
  def start
    super
    SenAnywhere.look
    @command_window = Window_SenCommand.new(90, 0)
    @info_window    = Window_SenInfo.new(90, 0, 460)
    top = (Graphics.height - @info_window.height - @command_window.height) / 2
    @info_window.y    = top
    @command_window.y = top + @info_window.height
    @command_window.set_handler(:one,    lambda { take(1) })
    @command_window.set_handler(:all,    lambda { take(SenAnywhere.to_full) })
    @command_window.set_handler(:high,   lambda { turn(100) })
    @command_window.set_handler(:low,    lambda { turn(0) })
    @command_window.set_handler(:cancel, method(:return_scene))
  end

  def take(n)
    Sound.play_recovery if SenAnywhere.take(n)
    show
  end

  def turn(n)
    Sound.play_ok
    SenAnywhere.sen = n
    show
  end

  def show
    @info_window.refresh
    @command_window.refresh
    @command_window.activate
  end

  def update
    super
    SenAnywhere.clear_request
  end
end

#==============================================================================
# ** Hotkey
#==============================================================================
class << Input
  alias senanywhere_update update
  def update
    senanywhere_update
    SenAnywhere.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias senanywhere_update update
  def update
    senanywhere_update
    senanywhere_check_open
  end

  def senanywhere_check_open
    return unless SenAnywhere.requested?
    if scene_changing? || $game_map.interpreter.running? || $game_message.visible
      SenAnywhere.clear_request
      return
    end
    return if $game_player.moving?
    SenAnywhere.clear_request
    Sound.play_ok
    SceneManager.call(Scene_SenAnywhere)
  end
end
