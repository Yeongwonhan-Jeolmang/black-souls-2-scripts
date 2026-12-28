#==============================================================================
# ** Infinite Items                           BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Using an item from the menu or in battle no longer uses it up: herbs,
#    flasks, bombs, resins, Homeward Bonedust and so on.
#
#  GOOD TO KNOW
#    - Items that give you something for good are still used up: souls,
#      permanent stat boosts, and sorcery and miracle scrolls. Otherwise
#      one of them would be worth endless levels. Set ONE_TIME_ITEMS to
#      true if you want those to last forever too.
#    - The souls that ask how many you want to use (Green Soul, Black Soul,
#      Dream Soul...) are always used up: the game's events take those.
#    - So are the things you need for the story, like Drink Me and Eat Me.
#    - Items that events take from you (keys, quest hand-ins, gifts),
#      materials and selling work as normal.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module InfiniteItems
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED        = true   # false = items are used up as normal
  ONE_TIME_ITEMS = false  # true = souls, stat boosts and scrolls last forever too
  EXCLUDE_IDS    = []     # item numbers that still get used up as normal

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  def self.keep?(item)
    return false unless opt(:ENABLED) && item.is_a?(RPG::Item) && !EXCLUDE_IDS.include?(item.id)
    return opt(:ONE_TIME_ITEMS) if one_time?(item)
    item.itype_id == 1          # 2 = key items: the story counts on them
  end

  # Raises a stat (effect 42), teaches a skill (43), or runs an event (44)
  # that gives souls.
  def self.one_time?(item)
    item.effects.any? do |e|
      e.code == 42 || e.code == 43 || (e.code == 44 && gives_souls?(e.data_id))
    end
  end

  def self.gives_souls?(event_id)
    event = $data_common_events[event_id]
    event && event.list.any? { |c| c.code == 125 && c.parameters[0] == 0 }
  end

  #--------------------------------------------------------------------------
  # * Some items' events give one back when it was used for nothing, like
  #   Homeward Bonedust where it doesn't work. One that wasn't used up
  #   doesn't need that, or you'd get a second one.
  #--------------------------------------------------------------------------
  def self.kept(item)
    @kept = item
  end

  # list: the event's commands. params: [item, 0 = more, 0 = a number, how many]
  def self.given_back?(list, params)
    return false unless @kept && params[0] == @kept.id && params[1] == 0
    @kept.effects.any? { |e| e.code == 44 && (ce = $data_common_events[e.data_id]) && ce.list.equal?(list) }
  end
end

class Game_Party < Game_Unit
  #--------------------------------------------------------------------------
  # * Using an item
  #--------------------------------------------------------------------------
  alias infiniteitems_consume_item consume_item
  def consume_item(item)
    keep = InfiniteItems.keep?(item)
    InfiniteItems.kept(keep ? item : nil)
    infiniteitems_consume_item(item) unless keep
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Change Items: don't give back what was never used up
  #--------------------------------------------------------------------------
  alias infiniteitems_command_126 command_126
  def command_126
    return if InfiniteItems.given_back?(@list, @params)
    infiniteitems_command_126
  end
end
