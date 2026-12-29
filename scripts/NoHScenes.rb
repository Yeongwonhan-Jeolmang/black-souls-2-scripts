#==============================================================================
# ** No H-Scenes                              BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    - Skips every H-scene. The game has its own setting for this (a
#      question when you make a character), but no way to change it
#      afterwards. This turns it on for any save.
#    - Removes the choices that lead to one, such as forcing yourself on
#      somebody. The other choices stay as they were.
#    - The "Rape" choice has a setting of its own: gone completely, or
#      still there but greyed out, so it can't be picked. Or off:
#      then it's left as the game has it. The scene is still skipped.
#
#  GOOD TO KNOW
#    - No ending is lost. Four choices that lead to a scene also move the
#      story on, so they stay under another name, and only the scene is
#      left out:
#        "Stay with her"      after beating Dinah: ending A
#        "Talk to her"        Node, once you can get ending B
#        "Say yes"            Griffy, near the end of the story there
#        "Keep her company"   in the Liddell house
#      Where the only other choice would be "Kill", there's "Spare her".
#    - Without the "Rape" choice you can't lock people up in your dungeon.
#      Nothing in the story needs it. The one item you miss is a piece of
#      Candy from Humpty Dumpty.
#    - It doesn't change enemy art, or remarks in normal conversations.
#    - It doesn't touch your save. Switch it off and the game goes back to
#      what you answered when you made your character.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module NoHScenes
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED      = true  # false = the game's own setting decides
  HIDE_CHOICES = true  # also remove the choices that lead to a scene
  RAPE_CHOICE  = :hide # :hide = that choice is gone, :grey = it's greyed out and
                       # can't be picked. Either way, also without HIDE_CHOICES.
                       # :off = left as the game has it, also with HIDE_CHOICES

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  SKIP_SWITCH = 20    # the game's own "don't show H-scenes"
  SCENES      = [96..102, 104..177, 235..257, 259..263, 305..341, 367..367].map { |r| r.to_a }.flatten   # common events

  # Without the colour codes some of them have.
  RAPE   = ["Rape", "Rape the twins"]
  HIDDEN = ["I want you to service me", "Make love", "Copulate", "Yes please", "Purchase her",
            "Go for it", "Just the usual", "Sexual relief", "Make her service me",
            "Make love to regular Mary", "Make love to tiny Mary", "With the Serpent God",
            "And with Bill too", "Service me", "Fuck her", "Make children", "Multiply", "Join her",
            "Service me with your chest", "Do 'Puff-Puff'", "Service with hand",
            "Service with mouth", "Make love normally", "Offer her \"Eat Me\"",
            "Do it only with the Mock Turtle", "Let Griffy join in", "Give Bunny Suit",
            "Grope her chest"]

  # These move the story on, so they're reworded instead, and what's said
  # after picking one is left out as well: map or common event => new text.
  LOVE     = "Make love"
  REWORDED = { [:map, 175] => "Stay with her", [:map, 57] => "Say yes",
               [:map, 193] => "Take her hand" }
  STAY     = ["Sleep together with her", "Keep her company"]
  # Node's covenant menu. Behind it is the way to ending B.
  NODE_MENU, B_READY, FINISHED, TALK = 80, 516, 514, "Talk to her"

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # The switch reads as on while the mod is, without being changed.
  def self.on?(switch)
    switch == SKIP_SWITCH && opt(:ENABLED)
  end

  # Common events that shouldn't run at all, wherever they're started from.
  def self.skip?(event)
    SCENES.include?(event) && opt(:ENABLED)
  end

  def self.plain(text); text.gsub(/\\+c\[\d+\]/i, ""); end

  # Still in the list, but it can't be picked.
  def self.greyed?(text)
    RAPE.include?(plain(text)) && opt(:ENABLED) && opt(:RAPE_CHOICE) == :grey
  end

  # What a choice becomes: another text, the same one, or nil for gone.
  #   list: the event's commands, to tell the one menu that needs it apart
  def self.reword(text, list = nil)
    return text unless opt(:ENABLED)
    name = plain(text)
    return opt(:RAPE_CHOICE) == :hide ? nil : text if RAPE.include?(name)
    return text unless opt(:HIDE_CHOICES)
    return STAY[1] if name == STAY[0]
    if name == LOVE
      place = REWORDED[[:map, $game_map.map_id]]
      return place if place
      return TALK if list && list.equal?($data_common_events[NODE_MENU].list) && $game_switches[B_READY] && !$game_switches[FINISHED]
    end
    HIDDEN.include?(name) ? nil : text
  end

  # A whole list. You're never left with nothing, or with only "Kill".
  def self.reword_all(list, commands = nil)
    texts = list.map { |text| reword(text, commands) }
    left  = texts.compact
    return texts if left == list
    return texts.map { "..." } if left.empty?
    texts[texts.index(nil)] = "Spare her" if texts.include?(nil) && left.all? { |t| plain(t) == "Kill" }
    texts
  end
end

class Game_Switches
  #--------------------------------------------------------------------------
  # * Get Switch: only what's read changes, never what's stored
  #--------------------------------------------------------------------------
  alias nohscenes_get []
  def [](switch_id)
    NoHScenes.on?(switch_id) || nohscenes_get(switch_id)
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Call Common Event
  #--------------------------------------------------------------------------
  alias nohscenes_command_117 command_117
  def command_117
    return if NoHScenes.skip?(@params[0])
    nohscenes_command_117
  end

  #--------------------------------------------------------------------------
  # * Show Choices, without the hidden ones. The game's own list is made
  #   first (script "選択肢拡張" joins lists and leaves some out by itself),
  #   then the unwanted ones are taken out of it. Each choice left still
  #   leads to its own branch, and Esc to the one it always did.
  #--------------------------------------------------------------------------
  alias nohscenes_setup_choices setup_choices
  def setup_choices(params)
    nohscenes_setup_choices(params)
    message = $game_message
    old     = message.choices.dup
    texts   = NoHScenes.reword_all(old, @list)
    return if old.empty? || texts == old
    kept    = (0...old.size).select { |i| texts[i] }
    pick    = message.choice_proc
    was     = @branch[@indent]
    leads   = (0..old.size).map { |i| pick.call(i); @branch[@indent] }   # the last one is Esc
    @branch[@indent] = was
    gone    = (0...old.size).any? { |i| texts[i].nil? && leads[i] == leads[old.size] }
    message.choice_cancel_type = 0 if gone
    message.choices.replace(kept.map { |i| texts[i] })
    enables = message.choice_enables
    message.choice_enables = kept.map { |i| enables[i] } + [enables[old.size]]
    help    = message.choice_help.dup
    message.choice_help.clear
    kept.each_with_index { |i, n| message.choice_help[n] = help[i] if help[i] }
    message.choice_proc = Proc.new do |n|
      @branch[@indent]  = leads[n < kept.size ? kept[n] : old.size]
      @nohscenes_quiet = @indent if n < kept.size && texts[kept[n]] != old[kept[n]]
    end
  end

  #--------------------------------------------------------------------------
  # * Show Text: left out inside a reworded choice
  #--------------------------------------------------------------------------
  alias nohscenes_command_101 command_101
  def command_101
    @nohscenes_quiet = nil if @nohscenes_quiet && @indent <= @nohscenes_quiet
    return nohscenes_command_101 unless @nohscenes_quiet
    @index += 1 while next_event_code == 401
  end

  alias nohscenes_clear clear
  def clear
    nohscenes_clear
    @nohscenes_quiet = nil
  end
end

class Window_ChoiceList < Window_Command
  #--------------------------------------------------------------------------
  # * A greyed out choice: Enter only buzzes on it
  #--------------------------------------------------------------------------
  alias nohscenes_make_command_list make_command_list
  def make_command_list
    nohscenes_make_command_list
    @list.each { |c| c[:enabled] = false if NoHScenes.greyed?(c[:name]) }
  end
end
