#==============================================================================
# ** Keep Everything                          BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    New Game Plus no longer takes away your tales, the Train Ticket and
#    your special rings.
#
#  GOOD TO KNOW
#    - Tales you've returned to the Fairy Tale Archive come back to your
#      bag, since its shelves are emptied. You can return them again.
#    - With the Train Ticket and Edith's Ring some ways are open from the
#      start: the train to Queensland, and the hidden parts of Ox Ward
#      University. Set KEY_ITEMS to false if you'd rather not have that.
#    - These are still taken, because they'd change the story: the Gate
#      Pass, Blackwell's Letter, Carnacki's Notebook and the tale of the
#      Snow Girl. So are Drink Me, Eat Me and the Lamp Sparks, which you
#      find again where they're needed.
#    - Everything else New Game Plus does stays the same.
#    - Switch it on before you start New Game Plus. It can't bring back what
#      an earlier one took.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module KeepEverything
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED     = true   # false = they're taken away as normal
  FAIRY_TALES = true   # keep the tales
  KEY_ITEMS   = true   # keep the Train Ticket and Edith's Ring
  RINGS       = true   # keep the Silver and Golden Ring of Avarice

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  NEXT_CYCLE = 201   # the common event that prepares New Game Plus
  TALES      = [186, 187, 188, 194, 195, 197, 198, 199] + (201..227).to_a + [229, 230]
  KEYS       = [73]        # Train Ticket
  KEY_RINGS  = [141]       # Edith's Ring
  RING_IDS   = [87, 88]    # Silver and Golden Ring of Avarice

  # tale => its shelf in the Fairy Tale Archive
  ARCHIVE = 181
  SHELVES = {
    194 => 13, 186 => 14, 187 => 14, 188 => 14, 197 => 15, 199 => 16, 195 => 17, 209 => 18, 202 => 19, 212 => 20,
    210 => 21, 219 => 22, 203 => 23, 221 => 24, 224 => 25, 204 => 26, 205 => 27, 201 => 28, 207 => 29, 208 => 30,
    211 => 31, 214 => 32, 215 => 33, 206 => 34, 216 => 35, 217 => 36, 225 => 37, 218 => 38, 222 => 39, 220 => 40,
    213 => 41, 223 => 42, 226 => 43,
  }

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # True while this command list is the one that prepares New Game Plus.
  def self.next_cycle?(list)
    ce = $data_common_events[NEXT_CYCLE]
    ce && list.equal?(ce.list) && opt(:ENABLED)
  end

  def self.keep_item?(id)
    return opt(:FAIRY_TALES) if TALES.include?(id)
    KEYS.include?(id) && opt(:KEY_ITEMS)
  end

  def self.keep_ring?(id)
    (KEY_RINGS.include?(id) && opt(:KEY_ITEMS)) || (RING_IDS.include?(id) && opt(:RINGS))
  end

  # A tale on its shelf goes back in the bag before the shelves are emptied.
  def self.take_down(id)
    return unless SHELVES[id] && $game_self_switches[[ARCHIVE, SHELVES[id], "A"]]
    $game_party.gain_item($data_items[id], 1) unless $game_party.has_item?($data_items[id])
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Change Items: don't take what's kept
  #--------------------------------------------------------------------------
  alias keepeverything_command_126 command_126
  def command_126
    if @params[1] == 1 && KeepEverything.next_cycle?(@list) && KeepEverything.keep_item?(@params[0])
      KeepEverything.take_down(@params[0])
    else
      keepeverything_command_126
    end
  end
  #--------------------------------------------------------------------------
  # * Change Armor: the same for the rings
  #--------------------------------------------------------------------------
  alias keepeverything_command_128 command_128
  def command_128
    return if @params[1] == 1 && KeepEverything.next_cycle?(@list) && KeepEverything.keep_ring?(@params[0])
    keepeverything_command_128
  end
end
