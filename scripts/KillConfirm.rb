#==============================================================================
# ** Kill Confirm                             BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Picking "Kill" in a conversation asks "Are you sure?" first. The cursor
#    starts on "No", and Esc also means no.
#
#    The same for every other choice that loses someone for good, like
#    "Finish him off". For those it says who you'd lose.
#
#  GOOD TO KNOW
#    - It covers every choice that starts with "Kill", such as "Kill both".
#    - Mabel and White Queen Node ask a second time by themselves, so you
#      aren't asked twice there.
#    - For choices without the word "Kill" it looks at what the choice does,
#      up to the next one. If a fight comes first, it counts what happens
#      when you win. What only comes of it much later isn't noticed.
#    - If every answer loses the same person, it doesn't ask: there's nothing
#      to choose.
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
  LOSSES  = true   # also ask for choices that lose someone without saying "Kill"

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
    return false unless index >= 0 && opt(:ENABLED)
    kill?(choices[index]) ? !@asks_itself : opt(:LOSSES) && !lost(choices[index]).empty?
  end

  #--------------------------------------------------------------------------
  # * Choices that lose someone without saying "Kill"
  #--------------------------------------------------------------------------
  # name, switches when they're dead or turn against you, switch when they're
  # locked up for good
  PEOPLE = [
    ["Node", [173]], ["Bill", [187, 191], 188], ["Dodo", [194, 200, 219], 195], ["Shisha", [204, 208, 209, 477], 203],
    ["The Duchess", [215], 220], ["The Hatter", [399, 479], 398], ["Mock Turtle", [417, 424, 162], 418],
    ["Wolris", [549, 567, 566], 550], ["Dum and Dee", [227, 228, 596], 226], ["Queen Lorina", [381], 382],
    ["Victoria", [430]], ["Jubjub", [459], 602], ["Bandersnatch", [454], 603], ["Jabberwock", [463], 604],
    ["Prickett", [449, 450]], ["Kuti", [554, 574], 555], ["Sho", [910], 911], ["Griffy", [411], 412],
    ["The Dormouse", [401], 403], ["The March Rabbit", [400], 402], ["Mary", [183], 642], ["Blackwell", [175], 902],
    ["Humpty Dumpty", [231]], ["Hein", [427]], ["Vernai", [467]], ["Zoa", [561], 562], ["Pumpkin-O'", [222]],
    ["Unis", [938], 939], ["Leiden", [941], 942], ["Gerda", [913], 914], ["Carnacki", [906]],
  ]
  NEXT_CYCLE = 201    # common event: New Game Plus

  def self.gone?(p); (p[1] + [p[2]]).compact.any? { |id| $game_switches[id] }; end

  # Called when choices are about to show: { text => [[name, locked up?]...] }
  def self.read(interpreter)
    @lost = {}
    return unless opt(:ENABLED) && opt(:LOSSES)
    iv = lambda { |n| interpreter.instance_variable_get(n) }
    list, here, all = iv[:@list], PEOPLE.reject { |p| gone?(p) }, []
    choices(list, iv[:@index]).each do |at, text|
      walk = Walk.new(iv[:@map_id], iv[:@event_id])
      walk.run(list, at + 1, list[at].indent)
      gone = here.map { |p| p[1].any? { |id| walk.on?(id) } ? [p[0], false] : p[2] && walk.on?(p[2]) ? [p[0], true] : nil }.compact
      all << gone
      @lost[text] = gone unless gone.empty? || kill?(text)
    end
    same = all.inject { |a, b| a & b } || []
    @lost.each_value { |l| l.reject! { |x| same.include?(x) } } if all.size > 1
  rescue StandardError
    @lost = {}      # better no question than no conversation
  end

  # Without colours and the conditions the game keeps in some texts.
  def self.plain(text)
    text.to_s.gsub(/\\+c\[\d+\]/i, "").gsub(/\s*(if|en)\([^\)]+\)/i, "").strip
  end

  def self.lost(text); (@lost || {})[plain(text)] || []; end

  # What the question says.
  def self.title(text)
    list = kill?(text) ? [] : lost(text)
    return "Are you sure?" if list.empty?
    return "You'd lose #{list.size} people for good." if list.size > 2
    names = list.map { |n, _| n }.join(" and ")
    return "You'd lose #{names} for good." unless list.all? { |_, jailed| jailed }
    "#{names} would be locked up for good."
  end

  # [where its commands start, text] of every choice. The game shows lists
  # that follow each other as one.
  def self.choices(list, index)
    found = []
    while list[index] && list[index].code == 102
      indent = list[index].indent
      list[index].parameters[0].each_with_index do |text, i|
        at = (index + 1...list.size).find { |n| list[n].indent == indent && (list[n].code == 404 || (list[n].code == 402 && list[n].parameters[0] == i)) }
        found << [at, plain(text)] if at && list[at].code == 402
      end
      index = (index + 1...list.size).find { |n| list[n].indent == indent && list[n].code == 404 } || list.size
      index += 1
    end
    found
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

  #==========================================================================
  # * Walk: goes through the commands without doing any of them, and notes
  #   which switches and variables they would change.
  #==========================================================================
  class Walk
    def initialize(map, event)
      @map, @event, @steps = map, event, 0
      @sw, @var = {}, {}
    end

    def switch(id);   @sw.key?(id) ? @sw[id] : $game_switches[id];    end
    def variable(id); @var.key?(id) ? @var[id] : $game_variables[id]; end

    # Is this switch turned on, that isn't yet?
    def on?(id); @sw[id] && !$game_switches[id]; end

    def run(list, i, base, depth = 0)
      while i < list.size
        c = list[i]
        return if base >= 0 && c.indent <= base
        return @stop = true if @stop || (@steps += 1) > 4000
        p = c.parameters
        case c.code
        when 102, 103, 104, 353 then return @stop = true
        when 111 then i = ahead(list, i, [411, 412]) unless true?(p, list, i)
        when 411 then i = ahead(list, i, [412])
        when 602, 603 then i = ahead(list, i, [602, 603, 604]) - 1
        when 113
          i = (i + 1...list.size).find { |n| list[n].code == 413 && list[n].indent < c.indent } || list.size
        when 115 then return
        when 117
          return @stop = true if p[0] == NEXT_CYCLE
          ce = $data_common_events[p[0]]
          # Not into scenes and long lists: they don't decide about this.
          run(ce.list, 0, -1, depth + 1) if ce && depth < 5 && !ce.name.start_with?("シーン")
          return if @stop
        when 119 then i = list.index { |x| x.code == 118 && x.parameters[0] == p[0] } || list.size
        when 121 then (p[0]..p[1]).each { |id| @sw[id] = p[2] == 0 }
        when 122 then set_variables(p)
        end
        i += 1
      end
    end

    def ahead(list, i, codes)
      (i + 1...list.size).find { |n| list[n].indent == list[i].indent && codes.include?(list[n].code) } || list.size
    end

    def set_variables(p)
      return unless p[3] < 2
      n = p[3] == 0 ? p[4] : variable(p[4])
      (p[0]..p[1]).each { |id| @var[id] = p[2] == 0 ? n : p[2] == 1 ? variable(id) + n : p[2] == 2 ? variable(id) - n : variable(id) }
    end

    # Is this condition true now? Switches and variables the walk has
    # changed count; for the rest the game itself answers.
    def true?(p, list, i)
      case p[0]
      when 0 then return switch(p[1]) == (p[2] == 0)
      when 1
        a, b = variable(p[1]), p[2] == 0 ? p[3] : variable(p[3])
        return [a == b, a >= b, a <= b, a > b, a < b, a != b][p[4]]
      when 12 then return false      # a script: don't run it just to look
      end
      ask = Game_Interpreter.new
      { :@map_id => @map, :@event_id => @event, :@list => [list[i], list[-1]], :@index => 0,
        :@indent => list[i].indent, :@params => p }.each { |n, v| ask.instance_variable_set(n, v) }
      ask.command_111
      ask.instance_variable_get(:@branch)[list[i].indent] ? true : false
    end
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Show Choices: look at where they lead
  #--------------------------------------------------------------------------
  alias killconfirm_setup_choices setup_choices
  def setup_choices(params)
    KillConfirm.look(@list, @index)
    KillConfirm.read(self)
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
    text = $game_message.choices[index]
    @killconfirm = [$game_message.choices.dup, index, $game_message.choice_enables]
    $game_message.choices.replace(["No", KillConfirm.kill?(text) ? "Yes, kill" : "Yes, do it"])
    $game_message.choice_enables = [true, true, true]   # the last one is Esc
    killconfirm_show(0)
    @killconfirm_title = Window_KillConfirm.new(self, @message_window, KillConfirm.title(text))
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
  def initialize(list, message, text)
    super(0, 0, 200, fitting_height(1))
    self.width = text_size(text).width + 16 + standard_padding * 2
    create_contents
    self.x = Graphics.width - width
    self.y = list.y < message.y ? list.y - height : list.y + list.height
    self.z = list.z + 1
    draw_text(0, 0, contents.width, line_height, text, 1)
  end
end
