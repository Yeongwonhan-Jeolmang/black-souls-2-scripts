#==============================================================================
# ** SEN Lens                                 BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press G on the map to see what SEN changes in the area you're in: who's
#    there, who won't talk to you, who attacks you and who's gone, with more
#    than 70 SEN, at 70, at 30 and at 0. The column you're in now is lit.
#
#  GOOD TO KNOW
#    - It goes by your save: people who died or moved on aren't listed, and
#      a change that comes with the story isn't one of SEN's.
#    - "No talk" means you can't understand them anymore. "Different" means
#      they're there, but it isn't the same as with more SEN.
#    - Things you can't use, like bloodstains, are left out.
#    - With the Route Finder mod, Left/Right also shows the whole area: all
#      maps of the zone you're in.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module SenLens
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  OPEN_KEY = 0x47   # G

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  SEN    = 38
  LEVELS = [100, 70, 30, 0]                     # one for each column
  TITLES = ["71+", "31-70", "1-30", "0"]
  STAGES = { 14 => 0, 15 => 30, 16 => 70 }      # switches the game sets with it
  # The game has these names only in Japanese.
  NAMES = {
    "麻袋女" => "Sack Woman", "門兵" => "Gate Soldier", "看板" => "Sign", "兎" => "Rabbit", "壁尻の兎" => "Rabbit",
    "壁嵌りトロール" => "Troll in the Wall", "患者" => "Patient", "漂流患者" => "Drifting Patient", "胸像" => "Bust",
    "靴磨きブーツ" => "Shoeshine Boots", "夢ピエロ" => "Dream Clown", "扉" => "Door", "釣り人" => "Fisherman",
    "獣被りブッチャー" => "Beastclad Butcher", "ベルマン" => "Bellman", "古時計" => "Old Clock", "娼婦" => "Prostitute",
    "トランプ守護者" => "Card Guardian", "トランプ庭師" => "Card Gardener", "料理人" => "Cook", "年寄りカキ" => "Old Oyster",
    "受付" => "Receptionist", "包帯の男" => "Bandaged Man", "犬男" => "Dog Man", "貴族風の男" => "Nobleman",
    "にわとり" => "Chicken", "ひよこ" => "Chick", "蟹" => "Crab", "カボチャ霊" => "Pumpkin Ghost", "ダックワース" => "Duckworth",
    "フクロウ" => "Owl", "奴隷后タビカット" => "Slave Empress", "奴隷帝シビメット" => "Slave Emperor", "黄色い熊" => "Yellow Bear",
    "赤い熊" => "Red Bear", "青い熊" => "Blue Bear", "カササギ" => "Magpie", "キツネ" => "Fox", "船乗り" => "Sailor",
    "アライグマ" => "Raccoon", "店主サハギン" => "Sahuagin Shopkeeper", "リス" => "Squirrel",
  }
  STATES = { :talk => ["Here", :plain], :mute => ["No talk", :warn], :fight => ["Enemy", :bad], :item => ["Here", :plain],
             :other => ["Different", :warn], :gone => ["-", :dim] }

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  Row = Struct.new(:name, :states, :count)

  # Which column you're in now.
  def self.column
    sen = $game_variables[SEN]
    sen > 70 ? 0 : sen > 30 ? 1 : sen > 0 ? 2 : 3
  end

  # Everything here that isn't the same at every SEN.
  def self.rows
    group($game_map.events.values.map { |ev| row(ev) }.compact)
  end

  def self.group(found)
    order = { :talk => 0, :fight => 1, :item => 2 }
    found.group_by { |r| [r.name, r.states] }.map { |(name, states), l| Row.new(name, states, l.size) }
         .sort_by { |r| [order[(r.states - [:gone, :mute, :other]).first] || 3, r.name] }
  end

  # The zone you're in and its other maps: [name, [maps]], or nil. That's the
  # Route Finder's list.
  def self.zone
    return nil unless defined?(RouteFinder)
    name, maps = RouteFinder::ZONES.find { |_, l| l.include?($game_map.map_id) }
    name && maps.size > 1 ? [name, maps - [$game_map.map_id]] : nil
  end

  # The events of a map you aren't on, as they'd be if you went there.
  def self.events_of(map)
    load_data(sprintf("Data/Map%03d.rvdata2", map)).events.map do |id, data|
      ev = Game_Event.allocate
      { :@map_id => map, :@id => id, :@event => data }.each { |n, v| ev.instance_variable_set(n, v) }
      ev
    end
  end

  def self.rows_of(map)
    events_of(map).map { |ev| row(ev, map) }.compact
  end

  def self.row(ev, map = $game_map.map_id)
    return nil if ev.instance_variable_get(:@erased)
    pages = LEVELS.map { |sen| at(sen) { ev.find_proper_page } }
    looks = LEVELS.zip(pages).map { |sen, page| at(sen) { Look.new(page, ev.id, map) } }
    states = looks.map { |l| l.state }
    return nil if states.uniq.size == 1 && (pages.uniq.size == 1 || states[0] == :gone)
    # The same kind of thing on another page: is it said differently?
    states.each_index { |i| states[i] = :other if i > 0 && states[i] == :talk && states[0] == :talk && looks[i].words != looks[0].words }
    return nil if states.uniq.size == 1
    Row.new(looks.map { |l| l.name }.compact.first || kind_name(looks), states, 1)
  end

  def self.kind_name(looks)
    return "Something to pick up" if looks.any? { |l| l.state == :item }
    looks.any? { |l| l.corpse } ? "Corpse to search" : "Something to look at"
  end

  # With this SEN, without telling the game.
  def self.at(sen)
    sw, var = $game_switches.instance_variable_get(:@data), $game_variables.instance_variable_get(:@data)
    old = [sw.values_at(*STAGES.keys), var[SEN]]
    STAGES.each { |id, limit| sw[id] = sen <= limit }
    var[SEN] = sen
    yield
  ensure
    STAGES.keys.zip(old[0]) { |id, v| sw[id] = v }
    var[SEN] = old[1]
  end

  #==========================================================================
  # * Look: what a page of an event is to you
  #==========================================================================
  class Look
    attr_reader :state, :name, :words, :corpse

    def initialize(page, event, map)
      @event, @map, @words = event, map, []
      @state = page && page.trigger < 3 ? read(page) : :gone
      @name ||= enemy_name if @state == :fight
    end

    def read(page)
      kind = nil
      list, i, steps = page.list, 0, 0
      while i < list.size && (steps += 1) < 300
        c = list[i]
        p = c.parameters
        case c.code
        when 108 then @called = p[0][/\ANW\S+\s(.+)/, 1]
        when 101
          text = []
          text << list[i += 1].parameters[0] while list[i + 1] && list[i + 1].code == 401
          @words << text
          garbled = garbled?(text.join)
          kind ||= garbled ? :mute : :talk
          @name ||= speaker(p[0]) unless garbled
          @called = nil
        when 102
          @words << p[0]
          @corpse = true if p[0].any? { |t| t =~ /corpse/i }
          return kind || :talk
        when 126, 127, 128 then kind ||= :item if p[1] == 0
        when 301
          @troop = p[0] == 0 ? p[1] : nil
          return :fight
        when 111 then i = ahead(list, i, [411, 412]) unless true?(p, list, i)
        when 411 then i = ahead(list, i, [412])
        when 115 then break
        end
        i += 1
      end
      kind || :gone
    end

    # The letters the game shows when you've lost too much SEN.
    def garbled?(text)
      plain = text.gsub(/\\\w*(\[\d*\])?/, "").delete(" \"")
      plain.size > 3 && plain.count("a-zA-Z.,'!?") < plain.size * 0.6 || plain =~ /[\u0400-\u04FF]/ ? true : false
    end

    def speaker(face)
      if @called
        name = NAMES[@called.strip]
        name ||= @called.strip if @called =~ /\A[\x20-\x7E]+\z/
      end
      name ||= A1_System::NameWindow::NAME_LIST[face] if defined?(A1_System::NameWindow)
      name = nil if name && name =~ /[^\x20-\x7E]|Actor/
      name
    end

    def enemy_name
      troop = @troop && $data_troops[@troop]
      member = troop && troop.members[0]
      name = member && $data_enemies[member.enemy_id].name
      name && !name.empty? ? name : "Enemy"
    end

    def ahead(list, i, codes)
      (i + 1...list.size).find { |n| list[n].indent == list[i].indent && codes.include?(list[n].code) } || list.size
    end

    def true?(p, list, i)
      return false if p[0] == 12      # a script: don't run it just to look
      ask = Game_Interpreter.new
      { :@map_id => @map, :@event_id => @event, :@list => [list[i], list[-1]], :@index => 0,
        :@indent => list[i].indent, :@params => p }.each { |n, v| ask.instance_variable_set(n, v) }
      ask.command_111
      ask.instance_variable_get(:@branch)[list[i].indent] ? true : false
    end
  end

  #--------------------------------------------------------------------------
  # * Hotkey (only while the game window is focused)
  #--------------------------------------------------------------------------
  GetAsyncKeyState    = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i')
  GetForegroundWindow = Win32API.new('user32', 'GetForegroundWindow', '', 'i')
  GAME_HWND = Win32API.new('user32', 'FindWindowA', 'pp', 'i').call('RGSS Player', 0)

  def self.poll_key
    down = (GetAsyncKeyState.call(OPEN_KEY) & 0x8000) != 0
    down &&= [0x10, 0x11, 0x12].all? { |k| (GetAsyncKeyState.call(k) & 0x8000) == 0 }   # not with Shift, Ctrl or Alt
    down &&= (GAME_HWND == 0 || GetForegroundWindow.call == GAME_HWND)
    @requested = true if down && !@was_down && SceneManager.scene.is_a?(Scene_Map)
    @was_down = down
  end

  def self.requested?;    @requested;         end
  def self.clear_request; @requested = false; end
end

#==============================================================================
# ** Windows
#==============================================================================
module SenLensColumns
  WIDTH = 88

  # Where column i starts.
  def column_x(i); contents_width - 4 - (SenLens::LEVELS.size - i) * WIDTH; end
end

class Window_SenLensHead < Window_Base
  include SenLensColumns

  def initialize
    super(0, 0, Graphics.width, fitting_height(1))
    change_color(system_color)
    draw_text(4, 0, 220, line_height, "SEN now: #{$game_variables[SenLens::SEN]}")
    SenLens::TITLES.each_with_index do |title, i|
      change_color(i == SenLens.column ? Color.new(255, 225, 120) : system_color)
      draw_text(column_x(i), 0, WIDTH, line_height, title, 1)
    end
  end
end

class Window_SenLens < Window_Selectable
  include SenLensColumns
  COLORS = { :warn => [255, 190, 110], :bad => [255, 130, 110], :dim => [140, 140, 140] }

  def initialize(y, height)
    @rows = []
    super(0, y, Graphics.width, height)
    activate
  end

  def rows=(list)
    @rows = list
    create_contents    # as tall as this list
    self.oy = 0
    refresh
    select(0)
  end

  # Left/Right switch between this map and the area.
  def cursor_right(wrap = false); end
  def cursor_left(wrap = false);  end

  def item_max; @rows ? @rows.size : 0; end

  def refresh
    super
    draw_text(4, 0, contents_width - 8, line_height, "SEN changes nothing here right now.") if item_max == 0
  end

  def draw_item(index)
    row = @rows[index]
    y = item_rect(index).y
    contents.font.size = 20
    now = SenLens.column
    contents.fill_rect(column_x(now), y, WIDTH, line_height, Color.new(255, 225, 120, 40))
    change_color(normal_color)
    name = row.count > 1 ? "#{row.name} x#{row.count}" : row.name
    contents.font.size -= 1 while contents.font.size > 13 && contents.text_size(name).width > column_x(0) - 12
    draw_text(4, y, column_x(0) - 8, line_height, name)
    contents.font.size = 18
    row.states.each_with_index do |state, i|
      text, color = SenLens::STATES[state]
      change_color(COLORS[color] ? Color.new(*COLORS[color]) : normal_color)
      draw_text(column_x(i), y, WIDTH, line_height, text, 1)
    end
    contents.font.size = Font.default_size
    change_color(normal_color)
  end
end

class Scene_SenLens < Scene_MenuBase
  def start
    super
    @head_window = Window_SenLensHead.new
    @help_window = Window_Help.new(1)
    @help_window.y = Graphics.height - @help_window.height
    y = @head_window.height
    @list_window = Window_SenLens.new(y, @help_window.y - y)
    @list_window.set_handler(:cancel, method(:return_scene))
    @zone  = SenLens.zone
    @here  = $game_map.events.values.map { |ev| SenLens.row(ev) }.compact
    @found = @here.dup
    @todo  = @zone ? @zone[1].dup : []
    show(false)
  end

  def show(area)
    @area = area
    @list_window.rows = SenLens.group(area ? @found : @here)
    help
  end

  def help
    text = @zone.nil? ? "Prescription Drugs raise your SEN by 30." :
           !@area     ? "This map.   Left/Right: all of #{@zone[0]}" :
           @todo.any? ? "All of #{@zone[0]}: looking..." : "All of #{@zone[0]}.   Left/Right: this map"
    @help_window.set_text(text)
  end

  def update
    super
    SenLens.clear_request
    return if scene_changing? || @zone.nil?
    if Input.trigger?(:LEFT) || Input.trigger?(:RIGHT)
      Sound.play_cursor
      show(!@area)
    elsif @area && @todo.any?
      @found += SenLens.rows_of(@todo.shift)     # one map a frame
      show(true) if @todo.empty?
    end
  end
end

#==============================================================================
# ** Hotkey
#==============================================================================
class << Input
  alias senlens_update update
  def update
    senlens_update
    SenLens.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias senlens_update update
  def update
    senlens_update
    senlens_check_open
  end

  def senlens_check_open
    return unless SenLens.requested?
    if scene_changing? || $game_map.interpreter.running? || $game_message.visible
      SenLens.clear_request
      return
    end
    return if $game_player.moving?
    SenLens.clear_request
    Sound.play_ok
    SceneManager.call(Scene_SenLens)
  end
end
