#==============================================================================
# ** Covenant Guard                           BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Before a choice breaks a covenant you've made, it says whose and which
#    level you'd lose, and asks if you want to go on. The cursor starts on
#    "No", and Esc also means no.
#
#  GOOD TO KNOW
#    - It looks at what the choice does up to the next choice. If a fight
#      comes first, it counts what happens when you win.
#    - With the Kill Confirm mod you're only asked once.
#    - Covenants can also end without a choice, like Shisha's smoking. The
#      Quest Tracker mod warns about those.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module CovenantGuard
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED = true   # false = no question

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # name, variable with the level, switch while you have it, switches when
  # they're lost to you
  Covenant = Struct.new(:name, :level, :made, :lost)
  COVENANTS = [
    Covenant.new("Node",         68,  157, [173]),           Covenant.new("Bill",         69,  169, [187, 191, 188]),
    Covenant.new("Dodo",         70,  196, [194, 200, 195]), Covenant.new("Shisha",       71,  71,  [204, 208, 209, 203]),
    Covenant.new("The Duchess",  72,  216, [215, 220]),      Covenant.new("Dum and Dee",  100, 591, [227, 228, 596, 226]),
    Covenant.new("Queen Lorina", 73,  384, [381, 382]),      Covenant.new("The Hatter",   74,  397, [399, 479, 398]),
    Covenant.new("Mock Turtle",  75,  419, [417, 424, 162, 418]), Covenant.new("Victoria", 76, 432, [430]),
    Covenant.new("Jubjub",       77,  460, [459, 602]),      Covenant.new("Bandersnatch", 78,  456, [454, 603]),
    Covenant.new("Jabberwock",   79,  464, [463, 604]),      Covenant.new("Prickett",     113, 634, [449, 450]),
    Covenant.new("Wolris",       81,  548, [549, 567, 566, 550]), Covenant.new("Kuti",    82,  556, [554, 574, 555]),
    Covenant.new("Sho",          887, 912, [910, 911]),
  ]

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  NEXT_CYCLE = 201    # common event: New Game Plus takes all of them, that's no news

  def self.have?(c)
    c.lost.none? { |id| $game_switches[id] } && ($game_switches[c.made] || $game_variables[c.level] > 0)
  end

  # Called when choices are about to show: { text => [covenants it breaks] }
  def self.read(interpreter)
    @breaks = {}
    mine = COVENANTS.select { |c| have?(c) }
    return if mine.empty? || !opt(:ENABLED)
    iv = lambda { |n| interpreter.instance_variable_get(n) }
    list = iv[:@list]
    choices(list, iv[:@index]).each do |at, text|
      walk = Walk.new(iv[:@map_id], iv[:@event_id])
      walk.run(list, at + 1, list[at].indent)
      broken = mine.select { |c| walk.breaks?(c) }
      @breaks[text] = broken unless broken.empty?
    end
  rescue StandardError
    @breaks = {}      # better no question than no conversation
  end

  def self.ask?(text)
    opt(:ENABLED) && !broken(text).empty?
  end

  def self.broken(text); (@breaks || {})[plain(text)] || []; end

  # Without colours and the conditions the game keeps in some texts.
  def self.plain(text)
    text.to_s.gsub(/\\+c\[\d+\]/i, "").gsub(/\s*(if|en)\([^\)]+\)/i, "").strip
  end

  def self.lines(text)
    list = broken(text)
    return ["Are you sure?"] if list.empty?
    said = list.first(4).map do |c|
      level = $game_variables[c.level]
      level > 0 ? "#{c.name}. You'd lose level #{level}." : "#{c.name}."
    end
    said << "and #{list.size - 4} more." if list.size > 4
    ["This breaks your covenant with"] + said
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

    def breaks?(c)
      c.lost.any? { |id| @sw[id] } || @sw[c.made] == false || (@var.key?(c.level) && @var[c.level] == 0 && $game_variables[c.level] > 0)
    end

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
  alias covenantguard_setup_choices setup_choices
  def setup_choices(params)
    CovenantGuard.read(self)
    covenantguard_setup_choices(params)
  end
end

#==============================================================================
# ** Window_ChoiceList - asks in the same window, then puts the choices back
#==============================================================================
class Window_ChoiceList
  #--------------------------------------------------------------------------
  # * Enter
  #--------------------------------------------------------------------------
  alias covenantguard_process_ok process_ok
  def process_ok
    if @covenantguard
      yes = (index == 1)
      covenantguard_back
      return covenantguard_process_ok if yes
      Sound.play_cancel
      Input.update
    elsif CovenantGuard.ask?($game_message.choices[index])
      Sound.play_ok
      Input.update
      covenantguard_ask
    else
      covenantguard_process_ok
    end
  end
  #--------------------------------------------------------------------------
  # * Esc: back to the choices
  #--------------------------------------------------------------------------
  alias covenantguard_process_cancel process_cancel
  def process_cancel
    return covenantguard_process_cancel unless @covenantguard
    covenantguard_back
    Sound.play_cancel
    Input.update
  end

  alias covenantguard_cancel_enabled? cancel_enabled?
  def cancel_enabled?
    @covenantguard ? true : covenantguard_cancel_enabled?
  end

  def covenantguard_ask
    lines = CovenantGuard.lines($game_message.choices[index])
    @covenantguard = [$game_message.choices.dup, index, $game_message.choice_enables]
    $game_message.choices.replace(["No", "Yes, break it"])
    $game_message.choice_enables = [true, true, true]   # the last one is Esc
    covenantguard_show(0)
    @covenantguard_title = Window_CovenantGuard.new(self, @message_window, lines)
  end

  def covenantguard_back
    choices, picked, enables = @covenantguard
    @covenantguard = nil
    covenantguard_close_title
    $game_message.choices.replace(choices)
    $game_message.choice_enables = enables
    covenantguard_show(picked)
  end

  def covenantguard_show(row)
    update_placement
    refresh
    select(row)
  end

  def covenantguard_close_title
    @covenantguard_title.dispose if @covenantguard_title && !@covenantguard_title.disposed?
    @covenantguard_title = nil
  end

  alias covenantguard_dispose dispose
  def dispose
    covenantguard_close_title
    covenantguard_dispose
  end
end

class Window_CovenantGuard < Window_Base
  def initialize(list, message, lines)
    super(0, 0, 200, fitting_height(lines.size))
    self.width = lines.map { |l| text_size(l).width }.max + 16 + standard_padding * 2
    create_contents
    self.x = Graphics.width - width
    self.y = list.y < message.y ? list.y - height : list.y + list.height
    self.y = [[y, 0].max, Graphics.height - height].min
    self.z = list.z + 1
    lines.each_with_index { |l, i| draw_text(0, i * line_height, contents.width, line_height, l, 1) }
  end
end
