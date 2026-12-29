#==============================================================================
# ** No SEN Loss                              BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Killing people, breaking things and everything else that lowers your
#    SEN no longer does. Only the loss is skipped: whatever you did still
#    happens, and you still get the souls and items.
#
#  GOOD TO KNOW
#    - Some of the game only happens at low SEN: the Nightmare Spirits, the
#      talks with Alice and Red Hood at 0 SEN, and with them endings F and
#      G. Ending E needs 0 SEN too.
#    - You can still lower it yourself. Black Souls, the Girl's Photo and
#      Blackwell's Blood Vial cost SEN as always (see ITEMS), and the Gear
#      of Madness still sets it to 0.
#    - A few story scenes set your SEN to 0. They still do.
#    - SEN you've already lost stays lost.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module NoSenLoss
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED = true  # false = lose SEN as normal
  ITEMS   = true  # items you use still cost SEN; false = they don't either

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  SEN = 38   # variable
  # The common events of the items: Blackwell's Blood Vial, Black Soul,
  # Tainted Black Soul, Girl's Photo
  ITEM_EVENTS = [47, 221, 222, 232]

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # True if this Control Variables command takes SEN and should be skipped.
  # Parameters: first variable, last variable, operation (1 = add, 2 = take
  # away), kind of value (0 = a number, 1 = a variable), value
  def self.skip?(params, list)
    return false unless params[0] == SEN && params[1] == SEN && [1, 2].include?(params[2])
    return false unless opt(:ENABLED)
    n = params[3] == 0 ? params[4] : params[3] == 1 ? $game_variables[params[4]] : 0
    n = -n if params[2] == 2
    n < 0 && !(opt(:ITEMS) && item?(list))
  end

  def self.item?(list)
    ITEM_EVENTS.any? { |id| (ce = $data_common_events[id]) && list.equal?(ce.list) }
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Control Variables: don't take SEN (giving and setting it still work)
  #--------------------------------------------------------------------------
  alias nosenloss_command_122 command_122
  def command_122
    return if NoSenLoss.skip?(@params, @list)
    nosenloss_command_122
  end
end
