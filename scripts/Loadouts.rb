#==============================================================================
# ** Loadouts                               BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Keeps up to five sets of your gear: weapon, shield, head, body and
#    rings.
#
#      T         put on the next set
#      Shift+T   open the list: save, change or clear sets
#
#    Each set can also leave out Techniques you don't need with it, so your
#    list in battle is shorter.
#
#    With the Boss Tracker mod, "Suggest for a boss..." in the list puts
#    together your best gear against the boss you pick, and shows what it
#    changes. Enter puts it on.
#
#  GOOD TO KNOW
#    - It's for your own character, not for companions.
#    - The game has no slots for them: you can always use everything you've
#      learned. Leaving one out only takes it off the list in battle while
#      you wear that set. A new one is always shown.
#    - If you've reinforced something since you saved the set, you get the
#      reinforced one. What you don't have anymore is skipped, and what you
#      had on in that place stays on.
#    - A suggestion goes by the damage you'd do and take, your HP and your
#      speed, weaknesses included. Special effects, like healing each turn or
#      more souls, aren't counted.
#    - Not in battle. If the game lets you change your weapon there, that
#      works as always.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module Loadouts
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  SWAP_KEY = 0x54   # next set; with Shift: the list (Windows key code); 0x54 = T

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  COUNT  = 5
  HEROES = 1..11    # the actors that are you: one for each class, 11 in the Chaos Dungeon
  SPELLS = 1        # skill type "Techniques": sorceries, miracles and weapon skills
  PLACES = ["Weapon", "Shield", "Head", "Body", "Ring"]

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  #--------------------------------------------------------------------------
  # * The sets, kept in your save. Each: { :gear => [...], :hide => [spells] }
  #--------------------------------------------------------------------------
  def self.sets
    $game_system.instance_variable_get(:@loadouts) || $game_system.instance_variable_set(:@loadouts, [])
  end

  # The places the game lets you change.
  def self.slots
    a = hero
    (0...a.equip_slots.size).select { |n| a.equip_change_ok?(n) }
  end

  # The set you put on last.
  def self.current;     $game_system.instance_variable_get(:@loadouts_on);    end
  def self.current=(i)  $game_system.instance_variable_set(:@loadouts_on, i); end

  def self.hero
    $game_party.members.find { |a| HEROES.include?(a.id) } || $game_party.members[0]
  end

  def self.gear_now
    hero.equips.map { |e| e && [e.is_a?(RPG::Weapon) ? :w : :a, e.id] }
  end

  def self.save(i)
    sets[i] = { :gear => gear_now, :hide => sets[i] ? sets[i][:hide] : [] }
    self.current = i
  end

  def self.clear(i)
    sets[i] = nil
    self.current = nil if current == i
  end

  def self.object(entry)
    entry && (entry[0] == :w ? $data_weapons : $data_armors)[entry[1]]
  end

  # "Knight's Sword+3" and "Knight's Sword" are the same sword.
  def self.base(item); item.name.sub(/\s*\+\d+\z/, ""); end
  def self.level(item); item.name[/\+(\d+)\z/, 1].to_i; end

  # The item itself if you have it, or else its best other version. nil if you
  # have neither.
  def self.owned(entry)
    item = object(entry)
    return nil unless item
    return item if have?(item)
    list = item.is_a?(RPG::Weapon) ? $data_weapons : $data_armors
    list.compact.select { |x| !x.name.empty? && base(x) == base(item) && x.etype_id == item.etype_id && have?(x) }.max_by { |x| level(x) }
  end

  def self.have?(item)
    $game_party.item_number(item) > 0 || hero.equips.include?(item)
  end

  def self.title(i)
    s = sets[i]
    return "Empty" unless s
    item = object(s[:gear][0]) || s[:gear].map { |g| object(g) }.compact[0]
    item ? (owned([item.is_a?(RPG::Weapon) ? :w : :a, item.id]) || item).name : "Nothing on"
  end

  #--------------------------------------------------------------------------
  # * Puts a set on. Returns what was missing.
  #--------------------------------------------------------------------------
  def self.wear(i)
    a      = hero
    gear   = sets[i][:gear]
    slots  = self.slots
    before = a.equips.dup
    hp, mp = a.hp, a.mp
    want   = slots.map { |n| owned(gear[n]) }
    lost   = slots.each_with_index.select { |n, k| gear[n] && want[k].nil? }.map { |n, _| object(gear[n]) }.compact
    # Everything that changes comes off first, so a ring can move to another
    # finger.
    slots.each_with_index { |n, k| a.change_equip(n, nil) unless a.equips[n] == want[k] }
    slots.each_with_index do |n, k|
      next if want[k].nil? || a.equips[n] == want[k]
      if $game_party.item_number(want[k]) > 0 && a.equippable?(want[k])
        a.change_equip(n, want[k])
      else
        lost << want[k]
      end
    end
    # Keep what you had where the set's own piece is missing.
    slots.each do |n|
      next unless a.equips[n].nil? && gear[n] && before[n]
      a.change_equip(n, before[n]) if $game_party.item_number(before[n]) > 0 && a.equippable?(before[n])
    end
    a.hp = [hp, a.mhp].min
    a.mp = [mp, a.mmp].min
    self.current = i
    lost.uniq
  end

  def self.worn?(i)
    s = sets[i]
    s && slots.all? { |n| (s[:gear][n] && owned(s[:gear][n])) == hero.equips[n] }
  end

  # The next saved set after this one, or nil.
  def self.next_set
    from = current || -1
    (1..COUNT).map { |n| (from + n) % COUNT }.find { |i| sets[i] }
  end

  # For the hotkey. Returns what to show.
  def self.swap
    i = next_set
    return "No loadouts yet. Press Shift+#{key_name} to save one" unless i
    return "Loadout #{i + 1}: already on" if worn?(i) && current == i
    lost = wear(i)
    text = "Loadout #{i + 1}: #{title(i)}"
    lost.empty? ? text : "#{text}   (missing: #{lost.map { |x| x.name }.join(', ')})"
  end

  def self.key_name
    k = opt(:SWAP_KEY)
    (0x30..0x5A).include?(k) ? k.chr : "the key"
  end

  #--------------------------------------------------------------------------
  # * Techniques
  #--------------------------------------------------------------------------
  def self.spells; hero.skills.select { |s| s.stype_id == SPELLS }; end

  def self.hidden?(actor, skill)
    s = current && sets[current]
    !!(s && skill && skill.stype_id == SPELLS && actor == hero && s[:hide].include?(skill.id))
  end

  def self.switch_spell(i, id)
    l = sets[i][:hide]
    l.include?(id) ? l.delete(id) : l.push(id)
  end

  #--------------------------------------------------------------------------
  # * Hotkey (only while the game window is focused)
  #--------------------------------------------------------------------------
  GetAsyncKeyState    = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i')
  GetForegroundWindow = Win32API.new('user32', 'GetForegroundWindow', '', 'i')
  GAME_HWND = Win32API.new('user32', 'FindWindowA', 'pp', 'i').call('RGSS Player', 0)

  def self.poll_key
    down = (GetAsyncKeyState.call(SWAP_KEY) & 0x8000) != 0
    down &&= [0x11, 0x12].all? { |k| (GetAsyncKeyState.call(k) & 0x8000) == 0 }   # not with Ctrl or Alt
    down &&= (GAME_HWND == 0 || GetForegroundWindow.call == GAME_HWND)
    if down && !@was_down && SceneManager.scene.is_a?(Scene_Map)
      @requested = (GetAsyncKeyState.call(0x10) & 0x8000) != 0 ? :list : :swap
    end
    @was_down = down
  end

  #--------------------------------------------------------------------------
  # * Your best gear against a boss, with the Boss Tracker mod
  #--------------------------------------------------------------------------
  def self.bosses
    return [] unless defined?(BossFight)
    [:story, :optional, :spirits, :winter, :people, :final].map { |k| BossTracker::BOSSES[k].reject { |b| BossTracker.beaten?(b) } }.flatten
  end

  def self.suggest(boss)
    BossFight.best_gear(boss).equips.map { |e| e && [e.is_a?(RPG::Weapon) ? :w : :a, e.id] }
  end

  # Puts it on without saving it.
  def self.wear_gear(gear)
    was, on = sets[COUNT], current
    sets[COUNT] = { :gear => gear, :hide => [] }
    lost = wear(COUNT)
    sets[COUNT] = was
    sets.pop while sets.size > COUNT
    self.current = on
    lost
  end

  def self.requested?;    @requested;       end
  def self.clear_request; @requested = nil; end
end

#==============================================================================
# ** Windows
#==============================================================================
class Window_LoadoutList < Window_Selectable
  WIDTH = 290
  SIZE  = 18

  def initialize(y)
    super(0, y, WIDTH, fitting_height(item_max))
    refresh
    select(Loadouts.current || 0)
    activate
  end

  def item_max; Loadouts::COUNT + (defined?(BossFight) ? 1 : 0); end
  def suggest?; index == Loadouts::COUNT; end

  def draw_item(i)
    rect = item_rect_for_text(i)
    if i == Loadouts::COUNT
      change_color(system_color)
      contents.font.size = SIZE
      draw_text(rect, "Suggest for a boss...")
      return change_color(normal_color)
    end
    change_color(Loadouts.worn?(i) ? Color.new(140, 255, 160) : normal_color, !Loadouts.sets[i].nil?)
    contents.font.size = SIZE
    draw_text(rect, "#{i + 1}  #{Loadouts.title(i)}")
    change_color(normal_color)
  end

  def update_help; @help_window.set = index; end
end

class Window_LoadoutDetails < Window_Base
  def initialize(y, height)
    super(Window_LoadoutList::WIDTH, y, Graphics.width - Window_LoadoutList::WIDTH, height)
  end

  def set_text(text); end   # what a list calls on its help window
  def clear; contents.clear; end

  # What the Boss Tracker's numbers say is best. Green: not what you have on.
  def show_suggestion(boss, gear)
    contents.clear
    contents.font.size = Window_LoadoutList::SIZE
    slots = Loadouts.slots
    slots.each_with_index do |n, row|
      change_color(system_color)
      draw_text(0, row * line_height, 70, line_height, Loadouts::PLACES[Loadouts.hero.equip_slots[n]])
      item = Loadouts.object(gear[n])
      change_color(item == Loadouts.hero.equips[n] ? normal_color : Color.new(140, 255, 160), !item.nil?)
      draw_text(74, row * line_height, contents.width - 74, line_height, item ? item.name : "-")
    end
    y  = (slots.size + 1) * line_height
    me = Loadouts.hero
    as = BossFight.copy(me)
    slots.each { |n| as.force_change_equip(n, Loadouts.object(gear[n])) }
    [["Turns", me, as, :hits], ["Damage", me, as, :taken]].each_with_index do |(label, a, b, what), k|
      x, z = BossFight.plan(boss, a), BossFight.plan(boss, b)
      change_color(system_color)
      draw_text(0, y + k * line_height, 74, line_height, label)
      change_color(normal_color)
      say = lambda { |p| what == :hits ? (p.hits >= BossFight::MOST ? "300+" : p.hits.to_s) : BossTracker.number(p.taken) }
      draw_text(74, y + k * line_height, contents.width - 74, line_height, "#{say[x]} → #{say[z]}")
    end
    change_color(normal_color, false)
    contents.font.size = 16
    ["Turns you need, and the damage you'd take in", "all of them. Special effects of rings aren't", "counted. Green: a change."].each_with_index { |t, k| draw_text(0, y + 60 + k * 20, contents.width, 20, t) }
    change_color(normal_color)
  end

  def about_suggestions
    contents.clear
    contents.font.size = Window_LoadoutList::SIZE
    ["Pick a boss, and this puts together", "your best gear against it: weapon,", "shield, armor and rings."].each_with_index { |t, k| draw_text(0, k * line_height, contents.width, line_height, t) }
  end

  def set=(i)
    return about_suggestions if i == Loadouts::COUNT
    contents.clear
    contents.font.size = Window_LoadoutList::SIZE
    s = Loadouts.sets[i]
    gone = false
    unless s
      change_color(normal_color, false)
      draw_text(0, 0, contents.width, line_height, "Nothing saved here yet.")
      return change_color(normal_color)
    end
    slots = Loadouts.slots
    slots.each_with_index do |n, row|
      change_color(system_color)
      draw_text(0, row * line_height, 70, line_height, Loadouts::PLACES[Loadouts.hero.equip_slots[n]])
      item = Loadouts.object(s[:gear][n])
      have = Loadouts.owned(s[:gear][n])
      change_color(item && !have ? knockout_color : normal_color, !item.nil?)
      gone ||= item && !have
      draw_text(74, row * line_height, contents.width - 74, line_height, item ? (have || item).name : "-")
    end
    y = (slots.size + 1) * line_height
    change_color(system_color)
    draw_text(0, y, 80, line_height, "Skills")
    change_color(normal_color)
    left = Loadouts.spells.count { |x| s[:hide].include?(x.id) }
    draw_text(74, y, contents.width - 74, line_height, left == 0 ? "All shown in battle" : "#{left} left out in battle")
    return unless gone
    change_color(knockout_color)
    draw_text(0, y + line_height * 2, contents.width, line_height, "Red: you don't have it anymore.")
    change_color(normal_color)
  end
end

class Window_LoadoutCommand < Window_Command
  def initialize
    @set = 0
    super(0, 0)
    self.openness = 0
    self.z = 200
    deactivate
  end

  def window_width; Window_LoadoutList::WIDTH; end
  def window_height; fitting_height(4); end

  def set=(i)
    @set = i
    refresh
    select(Loadouts.sets[i] ? 0 : 1)
  end

  def make_command_list
    full = !Loadouts.sets[@set].nil?
    add_command("Put it on", :wear, full)
    add_command(full ? "Replace with what's on" : "Save what's on", :save)
    add_command("Techniques", :spells, full && !Loadouts.spells.empty?)
    add_command("Clear", :clear, full)
  end
end

class Window_LoadoutBosses < Window_Selectable
  def initialize(y)
    @bosses = Loadouts.bosses
    super(0, y, Window_LoadoutList::WIDTH, Graphics.height - y)
    refresh
    hide
  end

  def item_max; @bosses ? @bosses.size : 0; end
  def boss; @bosses[index]; end

  def draw_item(i)
    contents.font.size = Window_LoadoutList::SIZE
    draw_text(item_rect_for_text(i), @bosses[i].name)
  end
end

class Window_LoadoutSpells < Window_Selectable
  def initialize(y, height)
    @spells = []
    super(Window_LoadoutList::WIDTH, y, Graphics.width - Window_LoadoutList::WIDTH, height)
    hide
  end

  def item_max; @spells ? @spells.size : 0; end
  def spell; @spells[index]; end

  def set=(i)
    @set    = i
    @spells = Loadouts.spells
    self.oy = 0
    create_contents
    refresh
    select(0)
  end

  def draw_item(i)
    rect = item_rect_for_text(i)
    on = !Loadouts.sets[@set][:hide].include?(@spells[i].id)
    change_color(normal_color, on)
    contents.font.size = Window_LoadoutList::SIZE
    draw_text(rect.x, rect.y, rect.width - 66, line_height, @spells[i].name)
    draw_text(rect, on ? "Shown" : "Left out", 2)
    change_color(normal_color)
  end
end

#==============================================================================
# ** Scene_Loadouts
#==============================================================================
class Scene_Loadouts < Scene_MenuBase
  HELP = { :list   => "Enter: choose a loadout   Esc: close",
           :menu   => "Enter: do this   Esc: back",
           :spells => "Enter: show or leave out in battle   Esc: back",
           :bosses => "Enter: your best gear against it   Esc: back",
           :gear   => "Enter: put it on   Esc: back" }

  def start
    super
    @help_window = Window_Help.new(1)
    @help_window.viewport = @viewport
    y = @help_window.height
    @details_window = Window_LoadoutDetails.new(y, Graphics.height - y)
    @details_window.viewport = @viewport
    @spells_window = Window_LoadoutSpells.new(y, Graphics.height - y)
    @spells_window.viewport = @viewport
    @spells_window.set_handler(:ok,     method(:on_spell))
    @spells_window.set_handler(:cancel, method(:on_spells_close))
    @list_window = Window_LoadoutList.new(y)
    @list_window.viewport = @viewport
    @list_window.help_window = @details_window
    @list_window.update_help
    @list_window.set_handler(:ok,     method(:on_set))
    @list_window.set_handler(:cancel, method(:return_scene))
    @command_window = Window_LoadoutCommand.new
    @command_window.viewport = @viewport
    @command_window.y = y + @list_window.height
    @command_window.set_handler(:wear,   method(:on_wear))
    @command_window.set_handler(:save,   method(:on_save))
    @command_window.set_handler(:spells, method(:on_spells))
    @command_window.set_handler(:clear,  method(:on_clear))
    @command_window.set_handler(:cancel, method(:on_menu_close))
    help(:list)
  end

  def help(what); @help_window.set_text(HELP[what]); end

  #--- Your best gear against a boss
  def on_suggest
    unless @bosses_window
      @bosses_window = Window_LoadoutBosses.new(@help_window.height)
      @bosses_window.viewport = @viewport
      @bosses_window.z = 150
      @bosses_window.set_handler(:ok,     method(:on_boss))
      @bosses_window.set_handler(:cancel, method(:on_boss_back))
      @bosses_window.select(0)
    end
    @gear    = nil
    @boss_at = @bosses_window.index
    help(:bosses)
    @list_window.hide
    @bosses_window.show.activate
  end

  # The first Enter shows it, the second puts it on.
  def on_boss
    boss = @bosses_window.boss
    if @gear
      Sound.play_equip
      Loadouts.wear_gear(@gear)
      @gear = nil
      @bosses_window.hide
      @list_window.show
      changed("It's on. To keep it, save it as a loadout.")
    elsif boss
      @gear = Loadouts.suggest(boss)
      @details_window.show_suggestion(boss, @gear)
      help(:gear)
      @bosses_window.activate
    else
      @bosses_window.activate
    end
  end

  def on_boss_back
    if @gear
      @gear = nil
      @details_window.about_suggestions
      help(:bosses)
      @bosses_window.activate
    else
      @bosses_window.hide
      @list_window.show.activate
      help(:list)
    end
  end

  def update
    super
    # Another boss: the gear on the right was for the last one.
    return if @bosses_window.nil? || @bosses_window.index == @boss_at
    @boss_at = @bosses_window.index
    return unless @gear
    @gear = nil
    @details_window.about_suggestions
    help(:bosses)
  end

  def on_set
    return on_suggest if @list_window.suggest?
    @command_window.set = @list_window.index
    @command_window.open.activate
    help(:menu)
  end

  def on_menu_close
    @command_window.close.deactivate
    @list_window.activate
    help(:list)
  end

  def changed(text = nil)
    @list_window.refresh
    @list_window.update_help
    on_menu_close
    @help_window.set_text(text) if text
  end

  def on_wear
    Sound.play_equip
    lost = Loadouts.wear(@list_window.index)
    changed(lost.empty? ? "Loadout #{@list_window.index + 1} is on." : "You don't have: #{lost.map { |x| x.name }.join(', ')}")
  end

  def on_save
    Loadouts.save(@list_window.index)
    changed("Saved as loadout #{@list_window.index + 1}.")
  end

  def on_clear
    Loadouts.clear(@list_window.index)
    changed("Loadout #{@list_window.index + 1} is empty now.")
  end

  def on_spells
    @command_window.deactivate
    @details_window.hide
    @spells_window.set = @list_window.index
    @spells_window.show.activate
    help(:spells)
  end

  def on_spell
    Loadouts.switch_spell(@list_window.index, @spells_window.spell.id)
    @spells_window.redraw_current_item
    @spells_window.activate
  end

  def on_spells_close
    @spells_window.hide.deactivate
    @details_window.show
    @list_window.update_help
    @command_window.activate
    help(:menu)
  end
end

#==============================================================================
# ** The Techniques you left out aren't in the list in battle
#==============================================================================
class Window_BattleSkill < Window_SkillList
  def include?(item)
    super && !Loadouts.hidden?(@actor, item)
  end
end

#==============================================================================
# ** Hotkey, and the line that says what you've put on
#==============================================================================
class << Input
  alias loadouts_update update
  def update
    loadouts_update
    Loadouts.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias loadouts_update update
  def update
    loadouts_update
    loadouts_check_key
    loadouts_fade
  end

  def loadouts_check_key
    what = Loadouts.requested?
    return unless what
    if scene_changing? || $game_map.interpreter.running? || $game_message.visible || $game_system.menu_disabled || Loadouts.hero.nil?
      Loadouts.clear_request
      return
    end
    return if $game_player.moving?
    Loadouts.clear_request
    if what == :list
      Sound.play_ok
      SceneManager.call(Scene_Loadouts)
    else
      Sound.play_equip
      loadouts_say(Loadouts.swap)
    end
  end

  def loadouts_say(text)
    unless @loadouts_line
      @loadouts_line = Sprite.new
      @loadouts_line.z = 210
      @loadouts_line.bitmap = Bitmap.new(Graphics.width - 40, 28)
      @loadouts_line.x = 20
      @loadouts_line.y = 40
    end
    b = @loadouts_line.bitmap
    b.clear
    b.font.size = 20
    w = [b.text_size(text).width + 24, b.width].min
    x = (b.width - w) / 2
    b.fill_rect(x, 0, w, 28, Color.new(0, 0, 0, 170))
    b.font.color = Color.new(255, 240, 200)
    b.draw_text(x + 8, 0, w - 16, 28, text, 1)
    @loadouts_line.opacity = 255
    @loadouts_time = 150
  end

  def loadouts_fade
    return unless @loadouts_line && @loadouts_time > 0
    @loadouts_time -= 1
    @loadouts_line.opacity = @loadouts_time * 10 if @loadouts_time < 25
  end

  alias loadouts_terminate terminate
  def terminate
    loadouts_terminate
    return unless @loadouts_line
    @loadouts_line.bitmap.dispose
    @loadouts_line.dispose
    @loadouts_line = nil
  end
end
