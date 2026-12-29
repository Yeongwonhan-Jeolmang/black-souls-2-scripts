#==============================================================================
# ** No Cooldowns                           BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Your skills never have to cool down: you can use the same one again on
#    your next turn. Works for your companions too, not for enemies.
#
#  GOOD TO KNOW
#    - Skills still cost what they cost. The Free Skills mod changes that.
#    - Skills that don't use up your turn can still only be used as often
#      in one turn as the game allows.
#    - Switched off in the middle of a battle, skills you've just used are
#      cooling down as if it had never been on.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module NoCooldowns
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED = true   # false = skills cool down as normal

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end
end

class Game_Actor < Game_Battler
  alias nocooldowns_skill_cooling? skill_cooling?
  def skill_cooling?(skill)
    return false if NoCooldowns.opt(:ENABLED)
    nocooldowns_skill_cooling?(skill)
  end
end
