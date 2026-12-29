#==============================================================================
# ** Ending Tracker                           BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press Shift+F7 on the map for a list of all eight endings, A to H.
#    Pick one to see what it needs, what you're still missing, and whether
#    you've locked yourself out.
#
#      Ready   go and get it now
#      Open    still possible
#      Closed  something it needs is lost until New Game Plus
#
#    A tick next to ending G means you've had it. It's the only one the
#    game keeps a record of.
#
#  GOOD TO KNOW
#    It checks the same switches the game itself checks. It never changes
#    anything.
#
#  SPOILERS
#    It names people and bosses you may not have reached yet, and tells you
#    how each ending is chosen.
#
#  CONTROLS
#    Up/Down pick an ending    Esc close
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module EndingTracker
  #============================================================================
  # SETTINGS
  #============================================================================

  OPEN_KEY  = 0x76   # used with Shift (Windows key code); 0x76 = F7 (plain F7 is God Mode)

  DONE_MARK = "●"    # done
  TODO_MARK = "○"    # not yet
  LOST_MARK = "×"    # can't be done any more

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  def self.sw(id);  $game_switches[id];  end
  def self.var(id); $game_variables[id]; end
  def self.any?(*ids); ids.any? { |i| sw(i) }; end

  STEPS      = 11    # bosses and milestones of the story
  LAST_STEP  = 10    # the attic door opens then
  SEN        = 38
  ALICE      = 10    # talks with Alice at 0 SEN
  RED_HOOD   = 9     # talks with Red Hood at 0 SEN
  LEAFS_RING = 131
  MARIA      = [519, 520]   # stood with Mary Ann, stood with Red Hood
  HIDDEN     = 518   # on the hidden route
  FINISHED   = 514   # an ending seen in this playthrough
  G_SEEN     = 524   # kept forever

  # Ending B needs all nine of these: name, variable with the covenant's
  # level, switches when it's lost, switch when they're locked up
  COVENANTS = [
    ["Node", 68, [173], nil], ["Bill", 69, [187, 191], 188], ["Dodo", 70, [194, 200], 195],
    ["Shisha", 71, [204, 208, 209], 203], ["The Duchess", 72, [215], 220], ["The Hatter", 74, [399, 479], 398],
    ["Mock Turtle", 75, [417, 424, 162], 418], ["Wolris", 81, [549, 566, 567], 550], ["Dum and Dee", 100, [227, 228, 596], 226],
  ]

  # Endings, in the order they're listed: [name, page, seen?]
  def self.endings
    ("A".."H").map { |n| ["Ending #{n}", n.downcase.to_sym, n == "G" && sw(G_SEEN)] }
  end

  # What one ending needs: lines of [mark, text]. The mark is true (done),
  # false (not yet), :lost, or nil for a plain note.
  def self.lines(page)
    send("lines_#{page}")
  end

  # :ready, :open or :closed
  def self.state(page)
    marks = lines(page).map { |l| l[0] }
    return :closed if marks.include?(:lost)
    marks.include?(false) ? :open : :ready
  end

  #--------------------------------------------------------------------------
  # * A, C, D and E: behind the attic door
  #--------------------------------------------------------------------------
  def self.attic
    steps = var(STEPS)
    open  = sw(502)
    list = []
    list << [:lost, "You're on the hidden route"] if sw(HIDDEN)
    list << [open || steps >= LAST_STEP, "#{LAST_STEP} steps of the story (#{steps})"]
    list << [open || sw(501), "Rest at a bonfire after that"]
    list << [open, "Talk to Node at the library's back door"]
    list
  end

  def self.lines_a
    attic + [[nil, "Go through the door, up to the attic, and beat Dinah. Then pick the first answer, the one that isn't red."],
             [nil, "Jubjub should be beaten or locked up before the 10th step. If not, nearly everyone is lost at your next rest."]]
  end

  def self.lines_c
    attic + [[nil, "Go through the door, up to the attic, and lose to Dinah."]]
  end

  def self.lines_d
    attic + [[var(SEN) > 0, "SEN above 0 (you have #{var(SEN)})"],
             [nil, "Beat Dinah in the attic, then pick the red answer."]]
  end

  def self.lines_e
    attic + [[var(SEN) <= 0, "SEN at 0 (you have #{var(SEN)})"],
             [nil, "Beat Dinah in the attic, then pick the red answer. Another fight follows, and you have to win it."]]
  end

  #--------------------------------------------------------------------------
  # * B: nine covenants
  #--------------------------------------------------------------------------
  def self.lines_b
    list = COVENANTS.map do |name, level, lost, jailed|
      gone = any?(*lost) || (jailed && sw(jailed))
      now  = var(level)
      [now >= 3 ? true : gone ? :lost : false, gone && now < 3 ? "#{name} is lost" : "#{name}: covenant level #{now} / 3"]
    end
    list << [sw(516), "Then rest at a bonfire"]
    list << [:lost, "You've already had another ending"] if sw(FINISHED)
    list << [nil, "Then open Node's covenant menu and pick the last thing that isn't Leave. Tell her you're tired, and pick the blue answer."]
    list
  end

  #--------------------------------------------------------------------------
  # * F and G: the hidden route, chosen when a new playthrough begins
  #--------------------------------------------------------------------------
  def self.lines_f; hidden(0, "Mary Ann", "Beat Little Girl Alice"); end
  def self.lines_g; hidden(1, "Red Hood", "Beat the Crawling Little Girls"); end

  def self.hidden(side, name, last)
    return on_hidden_route(side, name, last) if sw(HIDDEN)
    alice, red = var(ALICE), var(RED_HOOD)
    chosen = sw(517)
    # One of the talks is on the Beach of Grief, until that's flooded.
    drowned = sw(574) && !$game_self_switches[[26, 30, "A"]]
    list = [
      [chosen || alice >= 6 ? true : drowned ? :lost : false, "All 6 talks with Alice at 0 SEN (#{alice})"],
      [chosen || red >= 10, "10 talks with Red Hood at 0 SEN (#{red})"],
      [chosen || $game_party.has_item?($data_armors[LEAFS_RING], true), "Leaf's Ring in your bag or worn"],
      [chosen || sw(FINISHED) || sw(G_SEEN), "Any ending"],
      [chosen, "New Game Plus, at the library's mirror"],
      [nil, "Then pick Alice Liddell when you're asked who you're looking for, and stand with #{name} in the nightmare."],
    ]
    list << [nil, "Quest Tracker lists where those talks are."]
  end

  def self.on_hidden_route(side, name, last)
    other = sw(MARIA[1 - side])
    [
      [true, "You're on the hidden route"],
      [other ? :lost : sw(MARIA[side]), other ? "You stood with the other one" : "Stand with #{name}"],
      [false, last],
    ]
  end

  #--------------------------------------------------------------------------
  # * H: Winterbell
  #--------------------------------------------------------------------------
  def self.lines_h
    [
      [sw(G_SEEN), "Ending G"],
      [sw(653), "Meet Mabel by the Chaos Dungeon"],
      [sw(866), "Take the door in the Hidden Snow Garden"],
      [sw(888), "Beat Florence in the graveyard"],
      [any?(943, 944), "Win the duel in White Castletown"],
      [sw(994), "Find a way out of the Liddell house"],
      [any?(996, 997), "Reach the Throne of Winterbell"],
      [sw(1050), "Beat Grand Guignol"],
      [nil, "The way to the garden is in the Carroll River. It's only open while your SEN is above 30."],
      [nil, "At the Throne, clasp her hand. You can't save or come back after that."],
      [nil, "The game goes back to the title screen after this one."],
    ]
  end

  #--------------------------------------------------------------------------
  # * Hotkey (only while the game window is focused)
  #--------------------------------------------------------------------------
  GetAsyncKeyState    = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i')
  GetForegroundWindow = Win32API.new('user32', 'GetForegroundWindow', '', 'i')
  GAME_HWND = Win32API.new('user32', 'FindWindowA', 'pp', 'i').call('RGSS Player', 0)

  def self.poll_key
    down = (GetAsyncKeyState.call(OPEN_KEY) & 0x8000) != 0
    down &&= (GetAsyncKeyState.call(0x10) & 0x8000) != 0   # with Shift
    down &&= (GAME_HWND == 0 || GetForegroundWindow.call == GAME_HWND)
    @requested = true if down && !@was_down && SceneManager.scene.is_a?(Scene_Map)   # only on the map, so a press elsewhere isn't saved up for later
    @was_down = down
  end

  def self.requested?;    @requested;         end
  def self.clear_request; @requested = false; end
end

#==============================================================================
# ** Window_EndingList
#==============================================================================
class Window_EndingList < Window_Selectable
  WIDTH  = 226
  STATES = { :ready => ["Ready", [140, 220, 150]], :open => ["Open", nil], :closed => ["Closed", [255, 140, 120]] }

  def initialize(page_window)
    @endings = EndingTracker.endings
    @states  = @endings.map { |e| EndingTracker.state(e[1]) }
    super(0, 0, WIDTH, Graphics.height)
    @page_window = page_window
    refresh
    select(0)
  end

  def item_max; @endings ? @endings.size : 0; end

  def draw_item(index)
    name, _, seen = @endings[index]
    text, color = STATES[@states[index]]
    rect = item_rect_for_text(index)
    change_color(normal_color)
    draw_text(rect.x, rect.y, rect.width - 66, rect.height, seen ? "#{name} ✓" : name)
    change_color(Color.new(*color)) if color
    draw_text(rect, text, 2)
    change_color(normal_color)
  end

  def select(index)
    super
    return unless @page_window && index >= 0
    name, page, seen = @endings[index]
    @page_window.set(name, @states[index], seen, EndingTracker.lines(page))
  end
end

#==============================================================================
# ** Window_EndingPage - what the chosen ending needs
#==============================================================================
class Window_EndingPage < Window_Base
  HEADS = { :ready  => "Ready: go and get it.",
            :open   => "Still possible. Missing: ○",
            :closed => "Closed. The reason: ×" }

  def initialize
    x = Window_EndingList::WIDTH
    super(x, 0, Graphics.width - x, Graphics.height)
  end

  def set(title, state, seen, lines)
    contents.clear
    change_color(system_color)
    draw_text(0, 0, contents_width, line_height, title)
    draw_text(0, 0, contents_width, line_height, "Seen", 2) if seen
    _, color = Window_EndingList::STATES[state]
    change_color(color ? Color.new(*color) : normal_color)
    draw_text(0, line_height, contents_width, line_height, HEADS[state])
    y = line_height * 2 + 8
    noted = false
    contents.font.size = 20
    lines.each do |mark, text|
      if mark.nil? && !noted
        y += 8
        noted = true
      end
      wrap(mark, text).each do |line|
        draw_line(y, mark, line)
        y += line_height
      end
      y += 4 if mark.nil?
    end
    contents.font.size = Font.default_size
    change_color(normal_color)
  end

  # Notes run over as many lines as they need.
  def wrap(mark, text)
    return [text] unless mark.nil?
    text.split(" ").inject([""]) do |lines, word|
      longer = lines.last.empty? ? word : lines.last + " " + word
      if contents.text_size(longer).width <= contents_width - 12
        lines[0...-1] + [longer]
      else
        lines + [word]
      end
    end
  end

  def draw_line(y, mark, text)
    return draw_note(y, text) if mark.nil?
    change_color(mark == true ? Color.new(140, 220, 150) : mark == :lost ? Color.new(255, 140, 120) : normal_color)
    sign = mark == true ? EndingTracker::DONE_MARK : mark == :lost ? EndingTracker::LOST_MARK : EndingTracker::TODO_MARK
    draw_text(0, y, 24, line_height, sign)
    draw_text(26, y, contents_width - 26, line_height, text)
  end

  def draw_note(y, text)
    change_color(Color.new(200, 200, 200))
    draw_text(0, y, contents_width, line_height, text)
  end
end

#==============================================================================
# ** Scene_EndingTracker
#==============================================================================
class Scene_EndingTracker < Scene_MenuBase
  def start
    super
    @page_window = Window_EndingPage.new
    @page_window.viewport = @viewport
    @list_window = Window_EndingList.new(@page_window)
    @list_window.viewport = @viewport
    @list_window.set_handler(:cancel, method(:return_scene))
    @list_window.activate
  end
end

#==============================================================================
# ** Hooks
#==============================================================================
class << Input
  alias endingtracker_input_update update
  def update
    endingtracker_input_update
    EndingTracker.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias endingtracker_update update
  def update
    endingtracker_update
    endingtracker_check_open
  end

  def endingtracker_check_open
    return unless EndingTracker.requested?
    return EndingTracker.clear_request if scene_changing?
    if $game_map.interpreter.running? || $game_message.busy?
      EndingTracker.clear_request   # not during cutscenes / events
      return
    end
    return if $game_player.moving?     # wait until the step finishes
    EndingTracker.clear_request
    Sound.play_ok
    SceneManager.call(Scene_EndingTracker)
  end
end
