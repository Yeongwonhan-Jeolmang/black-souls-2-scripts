#==============================================================================
# ** Keep Souls on Death                      BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    When you die, the game takes all your souls and leaves them where you
#    fell (common events 11, 全滅処理, and 68, when you're carried off to
#    the dungeon). With this on you keep them.
#
#    Souls you dropped earlier, before switching this on, stay where they
#    are, so you can still go back for them. (Without the mod, dying again
#    loses them for good.) Respawning, the death counter and spending souls
#    anywhere else work as normal.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module KeepSouls
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED      = true       # false = drop your souls on death as normal
  DEATH_EVENTS = [11, 68]   # the common events that take your souls

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # What the death event uses to keep track of dropped souls. Skipping all
  # of it leaves souls dropped earlier exactly as they were.
  #   switch 69        souls are lying somewhere
  #   switches 248-378, 528-538   which map they're on
  #   variable 19      how many          21, 22, 23   map, x, y
  DROP_SWITCHES  = [69] + (248..378).to_a + (528..538).to_a
  DROP_VARIABLES = [19, 21, 22, 23]

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # True while this command list is one of the game's death events.
  def self.skip?(list)
    return false unless opt(:ENABLED)
    DEATH_EVENTS.any? { |id| (ce = $data_common_events[id]) && list.equal?(ce.list) }
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Control Switches: leave the dropped-souls switches alone
  #--------------------------------------------------------------------------
  alias keepsouls_command_121 command_121
  def command_121
    return if KeepSouls.skip?(@list) && KeepSouls::DROP_SWITCHES.include?(@params[0])
    keepsouls_command_121
  end
  #--------------------------------------------------------------------------
  # * Control Variables: leave the dropped-souls variables alone
  #--------------------------------------------------------------------------
  alias keepsouls_command_122 command_122
  def command_122
    return if KeepSouls.skip?(@list) && KeepSouls::DROP_VARIABLES.include?(@params[0])
    keepsouls_command_122
  end
  #--------------------------------------------------------------------------
  # * Change Gold: don't take the souls
  #--------------------------------------------------------------------------
  alias keepsouls_command_125 command_125
  def command_125
    return if KeepSouls.skip?(@list) && @params[0] == 1
    keepsouls_command_125
  end
end
