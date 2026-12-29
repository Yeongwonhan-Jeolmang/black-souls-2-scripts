#==============================================================================
# ** Choice Notes                             BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    In a conversation, shows what the choice under the cursor does before
#    you pick it: SEN, souls and items, covenants, someone you lose for
#    good, fights, and endings it leads to or locks you out of.
#
#  GOOD TO KNOW
#    - It's read from the game's own event, up to the next choice, and goes
#      by your save as it is now. For a fight it shows what happens when you
#      win.
#    - No note means nothing worth telling happens right away. What only
#      comes of it much later isn't always shown.
#    - Contains spoilers, of course. ENDINGS = false leaves out the ones
#      about endings. NO_SPOILERS = true only shows what it costs you, SEN
#      and fights: nothing about endings, who you gain or lose, or what you
#      get.
#    - Choices that lead to an H-scene have no note.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module ChoiceNotes
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED = true
  ENDINGS = true   # false = don't mention endings
  NO_SPOILERS = false   # true = only costs, SEN and fights

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  SEN, STEPS = 38, 11     # variables: sanity, steps of the story
  LAST_STEP  = 10         # the attic door opens then
  MAX_LINES  = 6

  # name, switches: covenant, dead, locked up; variable with the covenant's
  # level if ending B needs it
  Person = Struct.new(:name, :made, :dead, :jailed, :for_b)
  PEOPLE = [
    Person.new("Node",         157, 173, nil, 68),  Person.new("Bill",         169, 187, 188, 69),
    Person.new("Dodo",         196, 194, 195, 70),  Person.new("Shisha",       71,  204, 203, 71),
    Person.new("The Duchess",  216, 215, 220, 72),  Person.new("The Hatter",   397, 399, 398, 74),
    Person.new("Mock Turtle",  419, 417, 418, 75),  Person.new("Wolris",       548, 549, 550, 81),
    Person.new("Dum and Dee",  591, 227, 226, 100), Person.new("Queen Lorina", 384, 381, 382, nil),
    Person.new("Victoria",     432, 430, nil, nil), Person.new("Jubjub",       460, 459, 602, nil),
    Person.new("Bandersnatch", 456, 454, 603, nil), Person.new("Jabberwock",   464, 463, 604, nil),
    Person.new("Prickett",     634, 449, nil, nil), Person.new("Kuti",         556, 554, 555, nil),
    Person.new("Sho",          912, 910, 911, nil), Person.new("Griffy",       nil, 411, 412, nil),
    Person.new("The Dormouse", nil, 401, 403, nil), Person.new("The March Rabbit", nil, 400, 402, nil),
    Person.new("Mary",         nil, 183, 642, nil), Person.new("Blackwell",    nil, 175, 902, nil),
    Person.new("Humpty Dumpty", nil, 231, nil, nil), Person.new("Hein",        nil, 427, nil, nil),
    Person.new("Vernai",       nil, 467, nil, nil), Person.new("Zoa",          nil, 561, 562, nil),
    Person.new("Pumpkin-O'",   nil, 222, nil, nil), Person.new("Unis",         nil, 938, 939, nil),
    Person.new("Leiden",       nil, 941, 942, nil), Person.new("Gerda",        nil, 913, 914, nil),
    Person.new("Carnacki",     nil, 906, nil, nil), Person.new("Florence",     nil, 883, nil, nil),
  ]

  # Other switches that matter: [what to say, good/bad/none, an ending?]
  SWITCHES = {
    191 => ["Bill turns against you", :bad],
    219 => ["Dodo is lost", :bad],
    424 => ["Mock Turtle turns against you", :bad],
    217 => ["The Duchess is content", :good],
    189 => ["You can meet Bill now", :good],
    406 => ["You walk past", :none],
    477 => ["Shisha is lost", :bad],
    507 => ["Ending A", :none, true],
    508 => ["Ending B", :none, true],
    509 => ["Ending C", :none, true],
    510 => ["Ending D", :none, true],
    511 => ["Ending E, if you win", :none, true],
    512 => ["Ending F", :none, true],
    518 => ["Starts the hidden route", :none, true],
    519 => ["The way to ending F, if you win", :none, true],
    520 => ["The way to ending G, if you win", :none, true],
    916 => ["Unis' side: Leiden is against you", :none],
    915 => ["Leiden's side: Unis is against you", :none],
    895 => ["Florence finds peace", :good],
    997 => ["No way back, and no saving", :bad],
  }
  WAY_TO_B   = 191    # map: the start of ending B
  NEXT_CYCLE = 201    # common events
  DEATHS     = [11, 186, 269, 296, 298]

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  class << self
    attr_accessor :notes    # { text of the choice => [[line, :good/:bad/:none]...] }
  end

  # Called when the choices are about to show.
  def self.read(interpreter, params)
    self.notes = {}
    read_choices(interpreter, params)
  rescue StandardError
    self.notes = {}      # better no note than no conversation
  end

  def self.read_choices(interpreter, params)
    return unless opt(:ENABLED)
    iv = lambda { |n| interpreter.instance_variable_get(n) }
    list, index, map, event = iv[:@list], iv[:@index], iv[:@map_id], iv[:@event_id]
    choices(list, index).each do |at, text|
      next if defined?(NoHScenes) && NoHScenes.greyed?(text)   # it can't be picked
      next if FORCED.include?(text.gsub(/\\+c\[\d+\]/i, ""))
      shown = defined?(NoHScenes) ? NoHScenes.reword(text, list) : text
      next unless shown
      walk = Walk.new(map, event)
      walk.run(list, at + 1, list[at].indent)
      lines = walk.lines
      notes[shown] = lines unless lines.empty?
    end
  end

  FORCED = ["Rape", "Rape the twins"]

  # [where its commands start, text] of every choice. The game joins lists
  # that follow each other, and leaves a condition in some texts (script
  # "選択肢拡張").
  def self.choices(list, index)
    found = []
    while list[index] && list[index].code == 102
      indent = list[index].indent
      list[index].parameters[0].each_with_index do |text, i|
        at = branch(list, index, i)
        found << [at, text.gsub(/\s*(if|en)\([^\)]+\)/i, "")] if at
      end
      index = (index + 1...list.size).find { |n| list[n].indent == indent && list[n].code == 404 } || list.size
      index += 1
    end
    found
  end

  # Where the commands for choice i start.
  def self.branch(list, index, i)
    indent = list[index].indent
    (index + 1...list.size).each do |n|
      next unless list[n].indent == indent
      return n if list[n].code == 402 && list[n].parameters[0] == i
      return nil if list[n].code == 404
    end
    nil
  end

  def self.number(n);      n.abs.to_s.reverse.scan(/\d{1,3}/).join(",").reverse;      end
  def self.signed(n);      (n < 0 ? "-" : "+") + number(n);                          end

  #==========================================================================
  # * Walk: goes through the commands without doing any of them, and notes
  #   what they would do.
  #==========================================================================
  class Walk
    SKIP_TO = { 111 => [411, 412], 301 => [601, 602, 603, 604] }

    def initialize(map, event)
      @map, @event = map, event
      @sw, @var, @self = {}, {}, {}
      @gold = @sen = @story = 0
      @goods = Hash.new(0)
      @fight = @over = @cycle = @scene = @way_to_b = false
      @steps = 0
    end

    def switch(id);   @sw.key?(id) ? @sw[id] : $game_switches[id];      end
    def variable(id); @var.key?(id) ? @var[id] : $game_variables[id];   end

    # Runs until the indent drops to base or an end. :stop = nothing after
    # this can be known, :exit = this list ends here.
    def run(list, i, base, depth = 0)
      while i < list.size
        c = list[i]
        return nil if base >= 0 && c.indent <= base
        @steps += 1
        return :stop if @steps > 4000 || @over
        r = command(list, i, c, depth)
        return r if r == :stop || r == :exit
        i = r.is_a?(Integer) ? r : i + 1
      end
      nil
    end

    # The next command on the same level with one of these codes.
    def ahead(list, i, codes)
      (i + 1...list.size).find { |n| list[n].indent == list[i].indent && codes.include?(list[n].code) } || list.size
    end

    def command(list, i, c, depth)
      p = c.parameters
      case c.code
      when 102 then return question(list, i, depth)
      when 103, 104 then return :stop
      when 101 then return nil
      when 111 then return true?(p, list, i) ? nil : ahead(list, i, [411, 412]) + 1
      when 411 then return ahead(list, i, [412])     # the other half of a branch that ran
      when 113 then return leave_loop(list, i)
      when 115 then return :exit
      when 117 then return common(p[0], depth)
      when 119 then return list.index { |x| x.code == 118 && x.parameters[0] == p[0] }
      when 121 then (p[0]..p[1]).each { |id| @sw[id] = p[2] == 0 }
      when 122 then set_variables(p) unless defined?(NoSenLoss) && NoSenLoss.skip?(p, list)
      when 201 then @way_to_b = true if p[0] == 0 && p[1] == WAY_TO_B
      when 123 then @self[p[0]] = p[1] == 0
      when 125 then @gold += p[0] == 0 ? amount(p[1], p[2]) : -amount(p[1], p[2])
      when 126, 127, 128
        data = { 126 => $data_items, 127 => $data_weapons, 128 => $data_armors }[c.code]
        change_goods(c.code, data[p[0]], p[1] == 0 ? amount(p[2], p[3]) : -amount(p[2], p[3]))
      when 301 then @fight = true
      when 602, 603 then return ahead(list, i, [602, 603, 604])   # you got away, you lost
      when 353 then @over = true
      end
      nil
    end

    # Another question. If it comes to the same whatever you answer, the walk
    # goes on after it. If not, that's for the note of that question.
    def question(list, i, depth)
      done    = ahead(list, i, [404])
      answers = (i + 1...done).select { |n| [402, 403].include?(list[n].code) && list[n].indent == list[i].indent }
      walks = answers.map do |n|
        w = copy
        return :stop if w.run(list, n + 1, list[n].indent, depth)
        w
      end
      return :stop if walks.empty? || walks.map { |w| w.everything }.uniq.size > 1
      walks[0].instance_variables.each { |v| instance_variable_set(v, walks[0].instance_variable_get(v)) }
      done + 1
    end

    def copy
      w = dup
      [:@sw, :@var, :@self, :@goods].each { |v| w.instance_variable_set(v, instance_variable_get(v).dup) }
      w
    end

    def leave_loop(list, i)
      at = (i + 1...list.size).find { |n| list[n].code == 413 && list[n].indent < list[i].indent }
      at ? at + 1 : list.size
    end

    def common(id, depth)
      return @over = true  if DEATHS.include?(id)
      return (@cycle = true) && :stop if id == NEXT_CYCLE
      return nil if depth > 6 || (defined?(NoHScenes) && NoHScenes.skip?(id))
      return (@scene = true) && :stop if $data_common_events[id] && $data_common_events[id].name.start_with?("シーン")
      ce = $data_common_events[id]
      ce && run(ce.list, 0, -1, depth + 1) == :stop ? :stop : nil
    end

    def amount(type, n); type == 0 ? n : variable(n); end

    # Is this condition true now? Switches and variables the walk has
    # changed count; for the rest the game itself answers.
    def true?(p, list, i)
      case p[0]
      when 0 then return switch(p[1]) == (p[2] == 0)
      when 1 then return compare(variable(p[1]), p[2] == 0 ? p[3] : variable(p[3]), p[4])
      when 2 then return @self[p[1]] == (p[2] == 0) if @self.key?(p[1])
      when 7
        gold = $game_party.gold + @gold
        return p[2] == 0 ? gold >= p[1] : p[2] == 1 ? gold <= p[1] : gold < p[1]
      when 12 then return false      # a script: don't run it just to look
      end
      ask = Game_Interpreter.new
      { :@map_id => @map, :@event_id => @event, :@list => [list[i], list[-1]], :@index => 0,
        :@indent => list[i].indent, :@params => p }.each { |n, v| ask.instance_variable_set(n, v) }
      ask.command_111
      ask.instance_variable_get(:@branch)[list[i].indent] ? true : false
    end

    def compare(a, b, how)
      case how
      when 0 then a == b
      when 1 then a >= b
      when 2 then a <= b
      when 3 then a > b
      when 4 then a < b
      else a != b
      end
    end

    def set_variables(p)
      return (p[0]..p[1]).each { |id| @var[id] = other_value(p) } if p[2] == 0
      return unless p[3] == 0 || p[3] == 1
      n = amount(p[3], p[4])
      (p[0]..p[1]).each do |id|
        old = variable(id)
        now = p[2] == 1 ? old + n : p[2] == 2 ? old - n : old
        @sen   += now - old if id == SEN
        @story += now - old if id == STEPS
        @var[id] = now
      end
    end

    def other_value(p)
      return amount(p[3], p[4]) if p[3] < 2
      p[3] == 3 && p[4] == 7 && p[5] == 2 ? $game_party.gold + @gold : 0
    end

    def change_goods(code, item, n)
      return if item.nil?
      return if n < 0 && defined?(SkeletonKey) && code == 126 && item.id == SkeletonKey::KEY && SkeletonKey.on?
      return if n < 0 && !$game_party.has_item?(item, true) && @goods[item] <= 0
      n = -$game_party.item_number(item) if n < 0 && -n > $game_party.item_number(item)
      @goods[item] += n
    end

    #------------------------------------------------------------------------
    # * What there is to say, the worst first
    #------------------------------------------------------------------------
    def lines
      return [] if @scene
      ChoiceNotes.opt(:NO_SPOILERS) ? costs : everything
    end

    # Without spoilers: only what it costs you, SEN, and fights.
    def costs
      l = []
      l << [sen, @sen < 0 ? :bad : :good] if @sen != 0
      l << ["Starts a fight", :none] if @fight
      l << ["#{ChoiceNotes.signed(@gold)} souls", :none] if @gold < 0
      shorten(l + goods_lines.select { |text, _| text[0, 1] == "-" })
    end

    def sen; "#{'+' if @sen > 0}#{@sen} SEN"; end

    def everything
      return [["Game over", :bad]] if @over
      return [["Starts New Game Plus", :none]] if @cycle
      bad, good, plain = [], [], []
      endings = ChoiceNotes.opt(:ENDINGS)
      locks_b = people(bad, good)
      SWITCHES.each do |id, (text, kind, ending)|
        next if !@sw[id] || $game_switches[id] || (ending && !endings)
        { :bad => bad, :good => good, :none => plain }[kind] << [text, kind]
      end
      plain << ["The way to ending B", :none] if @way_to_b && endings
      bad   << ["Locks ending B", :bad] if locks_b && endings
      bad   << [sen, :bad]  if @sen < 0
      good  << [sen, :good] if @sen > 0
      good  << ["The story moves on", :good] if @story > 0
      if @story > 0 && variable(STEPS) >= LAST_STEP && $game_variables[STEPS] < LAST_STEP && [459, 602].none? { |s| switch(s) }
        bad << ["Your next rest loses nearly everyone", :bad]
      end
      plain.unshift(["Starts a fight", :none]) if @fight
      good << ["#{ChoiceNotes.signed(@gold)} souls", :good] if @gold > 0
      bad  << ["#{ChoiceNotes.signed(@gold)} souls", :none] if @gold < 0
      shorten(bad + plain + good + goods_lines)
    end

    def be(c); c.name.include?(" and ") ? "are" : "is"; end

    # Notes who you gain or lose. true if that rules out ending B.
    def people(bad, good)
      locks = false
      PEOPLE.each do |c|
        if c.dead && @sw[c.dead] && !$game_switches[c.dead]
          bad << ["#{c.name} #{be(c)} lost for good", :bad]
        elsif c.jailed && @sw[c.jailed] && !$game_switches[c.jailed]
          bad << ["#{c.name} #{be(c)} locked up for good", :bad]
        elsif c.made && @sw[c.made] && !$game_switches[c.made]
          good << ["Covenant with #{c.name}", :good]
          next
        else
          if c.for_b && @var[c.for_b] && @var[c.for_b] > $game_variables[c.for_b]
            good << ["Covenant level #{@var[c.for_b]}", :good]
          end
          next
        end
        locks = true if c.for_b && variable(c.for_b) < 3 && !$game_switches[514]
      end
      locks
    end

    def goods_lines
      @goods.reject { |_, n| n == 0 }.sort_by { |_, n| n < 0 ? 0 : 1 }.map do |item, n|
        ["#{n < 0 ? '-' : '+'} #{item.name}#{n.abs > 1 ? " x#{n.abs}" : ''}", n < 0 ? :none : :good]
      end
    end

    def shorten(all)
      return all if all.size <= MAX_LINES
      all[0, MAX_LINES - 1] + [["and #{all.size - MAX_LINES + 1} more", :none]]
    end
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Show Choices: look ahead before they come up
  #--------------------------------------------------------------------------
  alias choicenotes_setup_choices setup_choices
  def setup_choices(params)
    choicenotes_setup_choices(params)
    ChoiceNotes.read(self, params)
  end
end

#==============================================================================
# ** The note, next to the choices
#==============================================================================
class Window_ChoiceNote < Window_Base
  LINE   = 22
  SIZE   = 20
  COLORS = { :good => Color.new(130, 230, 130), :bad => Color.new(255, 150, 130), :none => Color.new(255, 255, 255) }

  attr_reader :lines

  def initialize(lines)
    @lines = lines
    super(0, 0, 200, LINE * lines.size + standard_padding * 2)
    contents.font.size = SIZE
    self.width = [lines.map { |t, _| text_size(t).width }.max + 12 + standard_padding * 2, Graphics.width].min
    create_contents
    contents.font.size = SIZE
    lines.each_with_index do |(text, kind), i|
      change_color(COLORS[kind])
      draw_text(4, i * LINE, contents.width - 8, LINE, text)
    end
  end

  # Above the choices, or below them when they're at the top. Beside them if
  # there's no room there.
  def place(list, message)
    self.x = Graphics.width - width
    self.y = list.y < message.y ? list.y - height : list.y + list.height
    if y < 0 || y + height > Graphics.height
      self.x = [list.x - width, 0].max
      self.y = [[list.y, Graphics.height - height].min, 0].max
    end
    self.z = list.z + 1
  end
end

class Window_ChoiceList
  alias choicenotes_update update
  def update
    choicenotes_update
    choicenotes_show
  end

  def choicenotes_show
    lines = choicenotes_lines
    return choicenotes_close unless lines
    return if @choicenotes_window && @choicenotes_window.lines.equal?(lines)
    choicenotes_close
    @choicenotes_window = Window_ChoiceNote.new(lines)
    @choicenotes_window.place(self, @message_window)
  end

  # Those of the choice under the cursor.
  def choicenotes_lines
    return nil unless active && open? && ChoiceNotes.notes && !ChoiceNotes.notes.empty?
    index >= 0 ? ChoiceNotes.notes[$game_message.choices[index]] : nil
  end

  def choicenotes_close
    @choicenotes_window.dispose if @choicenotes_window && !@choicenotes_window.disposed?
    @choicenotes_window = nil
  end

  alias choicenotes_dispose dispose
  def dispose
    choicenotes_close
    choicenotes_dispose
  end
end
