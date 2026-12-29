#==============================================================================
# ** Kill Confirm                             BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Picking "Kill" in a conversation asks "Are you sure?" first. The cursor
#    starts on "No", and Esc also means no.
#
#  GOOD TO KNOW
#    - It covers every choice that starts with "Kill", such as "Kill both".
#    - Mabel and White Queen Node ask a second time by themselves, so you
#      aren't asked twice there.
#    - Choices that lose someone without the word "Kill", like "Finish him
#      off", aren't covered.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module KillConfirm
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED = true   # false = no question

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # Without the colour codes.
  def self.kill?(text); text.to_s.gsub(/\\+c\[\d+\]/i, "") =~ /\AKill\b/; end

  def self.ask?(choices, index)
    return false if defined?(CovenantGuard) && CovenantGuard.ask?(choices[index])   # it asks already
    index >= 0 && kill?(choices[index]) && opt(:ENABLED) && !@asks_itself
  end

  # Does the game ask again by itself? Then "Kill" leads straight to more
  # choices, or these are the ones it led to.
  def self.look(list, index)
    @asks_itself = false
    list.each_with_index do |c, i|
      next unless c.code == 402 && kill?(c.parameters[1])
      n = i + 1
      n += 1 while list[n] && [101, 401, 108, 408].include?(list[n].code)
      next unless list[n] && list[n].code == 102
      return @asks_itself = true if n == index || (i > index && ours?(list, index, i))
    end
  rescue StandardError
    @asks_itself = false
  end

  # Is choice i one of the list shown at index? Lists that follow each other
  # are shown as one.
  def self.ours?(list, index, i)
    return false unless list[i].indent == list[index].indent
    (index + 1...i).each do |n|
      next unless list[n].indent == list[index].indent && list[n].code == 404
      return false unless list[n + 1].code == 102
    end
    true
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Show Choices: look at where they lead
  #--------------------------------------------------------------------------
  alias killconfirm_setup_choices setup_choices
  def setup_choices(params)
    KillConfirm.look(@list, @index)
    killconfirm_setup_choices(params)
  end
end

#==============================================================================
# ** Window_ChoiceList - asks in the same window, then puts the choices back
#==============================================================================
class Window_ChoiceList
  #--------------------------------------------------------------------------
  # * Enter
  #--------------------------------------------------------------------------
  alias killconfirm_process_ok process_ok
  def process_ok
    if @killconfirm
      yes = (index == 1)
      killconfirm_back
      return killconfirm_process_ok if yes
      Sound.play_cancel
      Input.update
    elsif KillConfirm.ask?($game_message.choices, index)
      Sound.play_ok
      Input.update
      killconfirm_ask
    else
      killconfirm_process_ok
    end
  end
  #--------------------------------------------------------------------------
  # * Esc: back to the choices
  #--------------------------------------------------------------------------
  alias killconfirm_process_cancel process_cancel
  def process_cancel
    return killconfirm_process_cancel unless @killconfirm
    killconfirm_back
    Sound.play_cancel
    Input.update
  end

  alias killconfirm_cancel_enabled? cancel_enabled?
  def cancel_enabled?
    @killconfirm ? true : killconfirm_cancel_enabled?
  end

  def killconfirm_ask
    @killconfirm = [$game_message.choices.dup, index, $game_message.choice_enables]
    $game_message.choices.replace(["No", "Yes, kill"])
    $game_message.choice_enables = [true, true, true]   # the last one is Esc
    killconfirm_show(0)
    @killconfirm_title = Window_KillConfirm.new(self, @message_window)
  end

  def killconfirm_back
    choices, picked, enables = @killconfirm
    @killconfirm = nil
    killconfirm_close_title
    $game_message.choices.replace(choices)
    $game_message.choice_enables = enables
    killconfirm_show(picked)
  end

  def killconfirm_show(row)
    update_placement
    refresh
    select(row)
  end

  def killconfirm_close_title
    @killconfirm_title.dispose if @killconfirm_title && !@killconfirm_title.disposed?
    @killconfirm_title = nil
  end

  alias killconfirm_dispose dispose
  def dispose
    killconfirm_close_title
    killconfirm_dispose
  end
end

class Window_KillConfirm < Window_Base
  TEXT = "Are you sure?"

  def initialize(list, message)
    super(0, 0, 200, fitting_height(1))
    self.width = text_size(TEXT).width + 16 + standard_padding * 2
    create_contents
    self.x = Graphics.width - width
    self.y = list.y < message.y ? list.y - height : list.y + list.height
    self.z = list.z + 1
    draw_text(0, 0, contents.width, line_height, TEXT, 1)
  end
end
