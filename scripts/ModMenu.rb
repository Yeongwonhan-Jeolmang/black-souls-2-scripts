#==============================================================================
# ** Mod Menu                                 BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press M on the map to open one menu for every mod.
#
#    - Every mod is listed; ones you haven't installed are greyed out
#      ("not installed") and can't be switched or saved.
#    - Everything is remembered in ModToggles.dat (game folder), across
#      saves.
#    - The mods are in groups: Cheats, Story, Battle, Map and Tools. "All"
#      still lists every one.
#    - The Presets page switches many mods at once: back to how they start,
#      the plain game, or all the cheats. You can keep two of your own, and
#      undo the last one.
#    - "Hotkeys" turns the other mods' hotkeys on or off (F3 Item Giver,
#      F4 Stealth Mode, F6 Chest Finder, F7 God Mode, F8 One-Hit Kill,
#      F11 Bonfire Teleport, Shift+F3 Quest Tracker, Shift+F7 Ending
#      Tracker, Shift+F8 Boss Tracker, Shift+F11 Soul Editor, N World Map,
#      R Route Finder, L Message Backlog, I Enemy Weaknesses,
#      E SEN Anywhere, B Shop Anywhere, U Level Up Anywhere,
#      G SEN Lens, T Loadouts).
#
#    - A mod's options also have its hotkey: press Enter on it, then the new
#      key. Mods that need Shift keep needing it.
#
#  CONTROLS
#      Enter       switch the selected mod on/off (or open it, for tools)
#      → / Shift   open that mod's options (mods marked "›")
#      Q / W       other group (Page Up / Page Down work too)
#      Esc         back / close
#
#  INSTALL
#    Insert a new slot ABOVE "Main" and BELOW all the other mods (it must
#    be the last mod in the list).
#
#==============================================================================

#==============================================================================
# ** ModSettings - one place where every mod's settings live
#------------------------------------------------------------------------------
#  Each mod asks ModSettings.opt(self, :NAME); if the player never changed
#  that setting, the value written at the top of that mod's script is used.
#==============================================================================
module ModSettings
  FILE = "ModToggles.dat"

  # Mods that start OFF until switched on in the menu.
  DEFAULT_OFF = [:KeepSouls, :AlwaysEscape, :InfiniteFlasks, :InfiniteItems, :NoSenLoss, :FreeUpgrades, :SkeletonKey,
                 :KeepEverything, :NoCooldowns, :FreeSkills]

  @keys = {}

  def self.load_file
    d = File.exist?(FILE) ? load_data(FILE) : {}
    d.is_a?(Hash) ? d : {}
  rescue
    {}
  end

  def self.data
    @data ||= load_file
  end

  def self.get(key, default = nil)
    data.key?(key) ? data[key] : default
  end

  # Read-modify-write, so values other scripts saved are never lost.
  def self.set(key, value)
    d = load_file
    d[key] = value
    save_data(d, FILE)
    @data = d
  rescue
    (@data ||= {})[key] = value
  end

  def self.key_for(mod, name)
    (@keys[mod] ||= {})[name] ||= :"mm_#{mod.name}_#{name}"
  end

  def self.opt(mod, name)
    k = key_for(mod, name)
    return data[k] if data.key?(k)
    return false if name == :ENABLED && DEFAULT_OFF.include?(mod.name.to_sym)
    mod.const_get(name)
  end

  def self.set_opt(mod, name, value)
    set(key_for(mod, name), value)
  end
end

#==============================================================================
# ** ModMenu - what the menu lists
#==============================================================================
module ModMenu
  #============================================================================
  # SETTINGS
  #============================================================================

  OPEN_KEY = 0x4D  # key that opens the menu (Windows key code); 0x4D = M

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # label, help, get, set, options, action, missing (file name when the
  # script isn't installed: the entry is then greyed out and does nothing),
  # key (its hotkey as text, shown on its row), state (what a preset's row
  # says on the right)
  Entry  = Struct.new(:label, :help, :get, :set, :options, :action, :missing, :key, :state) do
    def available?; missing.nil?; end
  end
  # label, help, kind (:bool / :cycle), get, set, values {value => text}
  Option = Struct.new(:label, :help, :kind, :get, :set, :values)

  # The pages of the menu. What isn't in one is only under "All".
  GROUPS = [
    ["Cheats", ["God Mode", "One-Hit Kill", "Stealth Mode", "Keep Souls", "Always Escape", "Infinite Flasks",
                "Infinite Items", "Free Skills", "No Cooldowns", "No SEN Loss", "Free Upgrades", "Skeleton Key",
                "Keep Everything", "Item Giver",
                "Soul Editor"]],
    ["Story",  ["Quest Tracker", "Boss Tracker", "Ending Tracker", "Kill Confirm", "Covenant Guard", "Choice Notes",
                "No H-Scenes"]],
    ["Battle", ["Enemy HP Display", "Enemy Weaknesses", "Damage Preview", "Turn Order"]],
    ["Map",    ["Exit Labels", "Trap Warnings", "Lost Souls Marker", "World Map", "Route Finder", "Chest Finder",
                "SEN Lens", "Chaos Dungeon Helper", "Mansion Clock", "Bonfire Teleport"]],
    ["Tools",  ["Message Backlog", "SEN Anywhere", "Shop Anywhere", "Level Up Anywhere", "Loadouts",
                "Borderless Fullscreen", "Hotkeys"]],
  ]

  def self.mod(name)
    Object.const_defined?(name) ? Object.const_get(name) : nil
  end

  # A greyed-out placeholder for a mod whose script isn't installed.
  # It has no get/set/action, so it can't change or save anything.
  def self.missing(list, label, name)
    list << Entry.new(label, "Not installed: add scripts/#{name}.rb above Mod Menu.",
                      nil, nil, [], nil, "#{name}.rb")
  end

  #--------------------------------------------------------------------------
  # * Hotkeys of the other mods
  #--------------------------------------------------------------------------
  def self.hotkeys?
    ModSettings.get(:mm_hotkeys, true)
  end

  def self.hotkeys=(on)
    ModSettings.set(:mm_hotkeys, !!on)
  end

  #--------------------------------------------------------------------------
  # * Builders
  #--------------------------------------------------------------------------
  def self.bool(m, const, label, help, &after)
    return nil unless m.const_defined?(const)
    Option.new(label, help, :bool,
               lambda { !!ModSettings.opt(m, const) },
               lambda { |v| ModSettings.set_opt(m, const, v); after.call(v) if after })
  end

  def self.cycle(m, const, label, help, values)
    return nil unless m.const_defined?(const)
    Option.new(label, help, :cycle,
               lambda { ModSettings.opt(m, const) },
               lambda { |v| ModSettings.set_opt(m, const, v) }, values)
  end

  # A mod switched by its ENABLED setting.
  def self.setting_mod(list, name, label, help, &opts)
    m = mod(name)
    return missing(list, label, name) unless m && m.const_defined?(:ENABLED)
    on = bool(m, :ENABLED, label, help)
    options = opts ? opts.call(m).compact : []
    list << Entry.new(label, help, on.get, on.set, options, nil)
  end

  # A mod with its own enabled?/set (God Mode, One-Hit Kill, Stealth).
  def self.switch_mod(list, name, label, help, &opts)
    m = mod(name)
    return missing(list, label, name) unless m && m.respond_to?(:set) && m.respond_to?(:enabled?)
    options = opts ? opts.call(m).compact : []
    list << Entry.new(label, help, lambda { m.enabled? }, lambda { |v| m.set(v) }, options, nil)
  end

  #--------------------------------------------------------------------------
  # * Presets: many mods at once. They only switch mods on and off; options
  #   stay as they are, and so do these:
  #--------------------------------------------------------------------------
  PERSONAL   = ["No H-Scenes", "Borderless Fullscreen", "Hotkeys"]
  CHEATS     = ["God Mode", "One-Hit Kill", "Stealth Mode", "Keep Souls", "Always Escape", "Infinite Flasks",
                "Infinite Items", "Free Skills", "No Cooldowns", "No SEN Loss", "Free Upgrades", "Skeleton Key",
                "Keep Everything"]
  OWN = [:mm_preset_1, :mm_preset_2]

  # The mods a preset can switch.
  def self.switches(list)
    list.select { |e| e.available? && e.get && e.set && !PERSONAL.include?(e.label) }
  end

  def self.now(list)
    Hash[switches(list).map { |e| [e.label, e.get.call ? true : false] }]
  end

  def self.apply(list, wanted)
    switches(list).each { |e| e.set.call(wanted[e.label]) if wanted.key?(e.label) && wanted[e.label] != (e.get.call ? true : false) }
    $game_map.need_refresh = true if $game_map
  end

  # What each preset switches: { label => on? }
  def self.normal(list)
    Hash[switches(list).map { |e| [e.label, !CHEATS.include?(e.label)] }]
  end

  def self.with(wanted, labels, on)
    labels.each { |n| wanted[n] = on if wanted.key?(n) }
    wanted
  end

  # The rows of the Presets page.
  def self.presets(list)
    all = now(list)
    l = [preset(list, "Normal", "How the mods start: no cheats.", normal(list)),
         preset(list, "Plain game", "Every mod off that can be switched.", with(all.dup, all.keys, false)),
         preset(list, "Cheats", "Normal, with all the cheats on.", with(normal(list), CHEATS, true))]
    OWN.each_with_index { |key, i| l << own_preset(list, i + 1, key) }
    before = ModSettings.get(:mm_preset_undo)
    l << preset(list, "Undo", "Back to how it was before the last preset.", before) if before.is_a?(Hash)
    l
  end

  def self.preset(list, label, help, wanted)
    e = Entry.new(label, help, nil, nil, [], lambda { use(list, wanted) })
    e.key = nil
    e.state = wanted.all? { |n, on| (x = list.find { |q| q.label == n }).nil? || x.get.nil? || (x.get.call ? true : false) == on } ? "Now" : ""
    e.state = "" if label == "Undo"
    e
  end

  def self.use(list, wanted)
    before = now(list)
    return "It's like that already." if before.merge(wanted.reject { |k, _| !before.key?(k) }) == before
    apply(list, wanted)
    ModSettings.set(:mm_preset_undo, before)
    n = now(list).count { |k, on| before[k] != on }
    "Switched #{n} mod#{'s' if n != 1}. Undo is at the bottom."
  end

  # Enter saves an empty one and uses a saved one; its options save over it.
  def self.own_preset(list, n, key)
    save = lambda { ModSettings.set(key, now(list)); "Saved what's on now." }
    kept = ModSettings.get(key)
    if kept.is_a?(Hash)
      e = preset(list, "My preset #{n}", "The mods you saved here.", kept)
      e.options = [Option.new("Save what's on now", "Replaces this preset.", :do, nil, save),
                   Option.new("Empty it", "Forgets this preset.", :do, nil, lambda { ModSettings.set(key, nil); "It's empty now." })]
    else
      e = Entry.new("My preset #{n}", "Enter: save what's on now.", nil, nil, [], save)
      e.state = "Empty"
    end
    e
  end

  #--------------------------------------------------------------------------
  # * Each mod's hotkey, shown on its row: [mod, setting, needs Shift].
  #   Read from the mod's own setting, so a changed key shows as changed.
  #--------------------------------------------------------------------------
  HOTKEYS = {
    "God Mode"         => [:GodMode,         :TOGGLE_KEY, false],
    "One-Hit Kill"     => [:OneHitKill,      :TOGGLE_KEY, false],
    "Stealth Mode"     => [:StealthMode,     :TOGGLE_KEY, false],
    "Message Backlog"  => [:MessageBacklog,  :OPEN_KEY,   false],
    "Item Giver"       => [:ItemGiver,       :OPEN_KEY,   false],
    "Soul Editor"      => [:SoulEditor,      :OPEN_KEY,   true],
    "Bonfire Teleport" => [:BonfireTeleport, :OPEN_KEY,   false],
    "Quest Tracker"    => [:QuestTracker,    :OPEN_KEY,   true],
    "Boss Tracker"     => [:BossTracker,     :OPEN_KEY,   true],
    "Ending Tracker"   => [:EndingTracker,   :OPEN_KEY,   true],
    "Chest Finder"     => [:ChestFinder,     :OPEN_KEY,   false],
    "World Map"        => [:WorldMap,        :OPEN_KEY,   false],
    "Route Finder"     => [:RouteFinder,     :OPEN_KEY,   false],
    "Enemy Weaknesses" => [:EnemyWeakness,   :OPEN_KEY,   false],
    "SEN Lens"         => [:SenLens,         :OPEN_KEY,   false],
    "SEN Anywhere"     => [:SenAnywhere,     :OPEN_KEY,   false],
    "Shop Anywhere"    => [:ShopAnywhere,    :OPEN_KEY,   false],
    "Level Up Anywhere" => [:LevelAnywhere,  :OPEN_KEY,   false],
    "Loadouts"         => [:Loadouts,        :SWAP_KEY,   false],
  }

  #--------------------------------------------------------------------------
  # * Other keys for the mods. Kept as { mod => key code }, and put into the
  #   mod's own setting, which is where it reads its key from.
  #--------------------------------------------------------------------------
  # What you can pick: letters, digits and F keys the game doesn't use itself.
  # M is this menu's, F5 is Borderless Fullscreen's.
  TAKEN_KEYS = "ZXASDQWM".unpack("C*") + [0x70, 0x71, 0x74, 0x78, 0x7B]     # F1, F2, F5, F9, F12
  FREE_KEYS  = ((0x41..0x5A).to_a + (0x30..0x39).to_a + (0x70..0x7B).to_a) - TAKEN_KEYS

  def self.own_keys
    k = ModSettings.get(:mm_keys)
    k.is_a?(Hash) ? k : {}
  end

  # The key a mod has now, as a Windows key code.
  def self.key_code(name, const)
    k = mod(name).const_get(const)
    k.is_a?(Symbol) ? 0x6F + k.to_s[/\d+/].to_i : k
  end

  def self.put_key(name, const, key)
    m = mod(name)
    m.send(:remove_const, const)
    m.const_set(const, key)
  end

  # When the game starts: the keys you've picked before.
  def self.load_keys
    @first_keys = {}
    HOTKEYS.each_value do |name, const, _|
      next unless mod(name) && mod(name).const_defined?(const)
      @first_keys[name] = mod(name).const_get(const)
      put_key(name, const, own_keys[name]) if FREE_KEYS.include?(own_keys[name])
    end
  end

  # Gives label's mod this key, or its first one with nil. Returns what
  # happened, as text.
  def self.change_key(label, key)
    name, const, shift = HOTKEYS[label]
    code = key || begin
      k = @first_keys[name]
      k.is_a?(Symbol) ? 0x6F + k.to_s[/\d+/].to_i : k
    end
    other = HOTKEYS.find do |l, (n, c, s)|
      # Loadouts uses its key with Shift too.
      l != label && mod(n) && mod(n).const_defined?(c) && key_code(n, c) == code && (s == shift || n == :Loadouts || name == :Loadouts)
    end
    text = (shift ? "Shift+" : "") + key_name(code)
    return "#{text} is already #{other[0]}'s key." if other
    keys = own_keys.dup
    key ? keys[name] = key : keys.delete(name)
    ModSettings.set(:mm_keys, keys)
    put_key(name, const, key || @first_keys[name])
    "#{label}: #{text}"
  end

  def self.reset_keys
    HOTKEYS.each_value { |name, const, _| put_key(name, const, @first_keys[name]) if @first_keys[name] }
    ModSettings.set(:mm_keys, {})
    "All hotkeys are back to how they came."
  end

  # The option on a mod's page. The menu asks for the key.
  def self.key_option(label)
    Option.new("Hotkey", "Enter, then press the new key.", :key, lambda { hotkey_text(label) }, lambda { |key| change_key(label, key) })
  end

  # While you're picking one, no hotkey does anything.
  class << self; attr_accessor :picking; end

  # The key that's held now, or nil. Also Esc and Backspace.
  def self.held_key
    return nil unless GAME_HWND == 0 || GetForegroundWindow.call == GAME_HWND
    (FREE_KEYS + TAKEN_KEYS + [0x1B, 0x08, 0x0D, 0x20]).find { |k| (GetAsyncKeyState.call(k) & 0x8000) != 0 }
  end

  # A key as text: F1-F12, A-Z, 0-9, or the symbol's name (:F7).
  def self.key_name(k)
    return k.to_s if k.is_a?(Symbol)
    return nil unless k.is_a?(Integer)
    return "F#{k - 0x6F}" if k.between?(0x70, 0x7B)
    return k.chr if k.between?(0x30, 0x39) || k.between?(0x41, 0x5A)
    sprintf("key %02X", k)
  end

  def self.hotkey_text(label)
    name, const, shift = HOTKEYS[label]
    m = name && mod(name)
    return nil unless m && m.const_defined?(const)
    k = (m.respond_to?(:opt) ? m.opt(const) : m.const_get(const)) rescue m.const_get(const)
    t = key_name(k)
    t && (shift ? "Shift+" + t : t)
  end

  def self.entries
    l = []
    switch_mod(l, :GodMode, "God Mode", "No damage and no harmful statuses.") do |m| [
      bool(m, :BLOCK_MP_DAMAGE, "Block MP damage", "Enemies can't drain or damage your MP."),
      bool(m, :BLOCK_TP_DAMAGE, "Block TP damage", "Enemies can't drain or damage your TP."),
      bool(m, :SAFE_FALLS, "Safe falls", "Deadly drops put you back where you stood."),
      bool(m, :SHOW_BANNER, "On/off banner", "Show a banner when it's switched.")] end

    switch_mod(l, :OneHitKill, "One-Hit Kill", "Your attacks defeat enemies in one hit.") do |m| [
      bool(m, :ALWAYS_HIT, "Never miss", "Your attacks can't miss, be evaded or countered."),
      bool(m, :SHOW_BANNER, "On/off banner", "Show a banner when it's switched.")] end

    switch_mod(l, :StealthMode, "Stealth Mode", "Enemies never notice or run at you.") do |m| [
      bool(m, :NO_ENEMY_BUMPS, "No enemy bumps", "Enemies can't start fights by touching you."),
      bool(m, :SEE_THROUGH, "See-through look", "Look see-through while it's on."),
      bool(m, :SHOW_BANNER, "On/off banner", "Show a banner when it's switched.")] end

    setting_mod(l, :KeepSouls, "Keep Souls", "Don't drop souls when you die.")

    setting_mod(l, :AlwaysEscape, "Always Escape", "Escape never fails (not in boss fights).")

    setting_mod(l, :InfiniteFlasks, "Infinite Flasks", "Herb Flasks don't run out.") do |m| [
      bool(m, :REFILL_ONLY, "Only refill after battle", "Flasks run out, but refill after each battle.")] end

    setting_mod(l, :InfiniteItems, "Infinite Items", "Using an item doesn't use it up.") do |m| [
      bool(m, :ONE_TIME_ITEMS, "Souls and boosts too", "Also souls, stat boosts and scrolls.")] end

    setting_mod(l, :FreeSkills, "Free Skills", "Your skills and spells cost no MP or HP.")

    setting_mod(l, :NoCooldowns, "No Cooldowns", "Your skills never have to cool down.")

    setting_mod(l, :NoSenLoss, "No SEN Loss", "Killing and cruel choices don't lower your SEN.") do |m| [
      bool(m, :ITEMS, "Items still cost SEN", "Black Souls, Girl's Photo, Blackwell's Blood Vial.")] end

    setting_mod(l, :FreeUpgrades, "Free Upgrades", "Reinforcing weapons takes no ore.")

    setting_mod(l, :SkeletonKey, "Skeleton Key", "Master Key doors open without a key.")

    setting_mod(l, :KeepEverything, "Keep Everything", "New Game Plus doesn't take your special items.") do |m| [
      bool(m, :FAIRY_TALES, "Tales", "Also brings back the ones on the shelves."),
      bool(m, :KEY_ITEMS, "Key items", "Train Ticket and Edith's Ring: some ways open early."),
      bool(m, :RINGS, "Rings of Avarice", "The silver and the golden one.")] end

    setting_mod(l, :KillConfirm, "Kill Confirm", "Asks if you're sure when you pick Kill.") do |m| [
      bool(m, :LOSSES, "Other losses", "Also choices that lose someone without saying Kill.")] end

    setting_mod(l, :CovenantGuard, "Covenant Guard", "Asks before a choice breaks a covenant of yours.")

    setting_mod(l, :ChoiceNotes, "Choice Notes", "Shows what a choice does before you pick it.") do |m| [
      bool(m, :NO_SPOILERS, "No spoilers", "Only costs, SEN and fights."),
      bool(m, :ENDINGS, "Endings", "Also say which ending it leads to or locks.")] end

    setting_mod(l, :NoHScenes, "No H-Scenes", "Skips every H-scene. The story still goes on.") do |m| [
      bool(m, :HIDE_CHOICES, "Remove choices", "Also remove the choices that lead to one."),
      cycle(m, :RAPE_CHOICE, "\"Rape\" choice", "Hidden, greyed out, or off: as the game has it.",
            { :hide => "Hidden", :grey => "Greyed out", :off => "Off" })] end

    setting_mod(l, :EnemyHPDisplay, "Enemy HP Display", "Shows enemy HP numbers in battle.") do |m| [
      cycle(m, :FORMAT, "Number style", "How the HP is written.",
            { :current_max => "HP / max", :current => "HP", :percent => "%" }),
      bool(m, :TURNS, "Turns of statuses", "How many turns each status still lasts.")] end

    setting_mod(l, :EnemyWeakness, "Enemy Weaknesses", "What enemies are weak and immune to, in battle.") do |m| [
      bool(m, :ON_TARGET, "While picking a target", "Off: only with its key."),
      bool(m, :IN_LIST, "In the skill list", "\"Weak\" next to skills that hit a weakness."),
      bool(m, :STATUSES, "Statuses", "Also poison, sleep and so on."),
      bool(m, :ALERT, "Break alert", "Says when an enemy is charging, and to use Break.")] end

    setting_mod(l, :DamagePreview, "Damage Preview", "What your attack or healing will do.") do |m| [
      bool(m, :AREA, "Attacks on everyone", "Shown while they're selected in the list."),
      bool(m, :HEALING, "Healing", "How much it heals, and how much is wasted."),
      bool(m, :DANGER, "Damage you'd take", "The strongest attack the enemies can do next."),
      bool(m, :CHANCES, "Chances", "The chance to hit and to do a critical hit.")] end

    setting_mod(l, :TurnOrder, "Turn Order", "Shows who acts next in battle.") do |m| [
      bool(m, :COUNT, "Hits before you", "Mark and count the enemy turns before yours."),
      bool(m, :BIG, "Big attacks", "Mark enemies that are charging a big attack.")] end

    setting_mod(l, :BorderlessFullscreen, "Borderless Fullscreen", "Alt+Enter or F5. Keeps your resolution.") do |m| [
      bool(m, :START_FULLSCREEN, "Start in fullscreen", "Go fullscreen when the game starts."),
      bool(m, :KEEP_SHAPE, "Keep the shape", "Black sides. Off: stretch over the whole screen."),
      bool(m, :SHARP, "Sharp pixels", "Even pixels. Off: bigger, but rough letters.")] end

    l << Entry.new("Hotkeys", "Keep the mods' hotkeys working (F keys and letters).",
                   lambda { ModMenu.hotkeys? }, lambda { |v| ModMenu.hotkeys = v },
                   [Option.new("All hotkeys as they came", "Forgets the keys you've picked.", :do, nil, lambda { reset_keys })], nil)

    if mod(:MessageBacklog) && defined?(Scene_MessageBacklog)
      ml = mod(:MessageBacklog)
      l << Entry.new("Message Backlog", "Read back dialogue you went through too fast.", nil, nil,
                     [bool(ml, :ENABLED, "Keep new messages", "Off: nothing new is saved."),
                      bool(ml, :SHOW_FACES, "Faces", "Show the face pictures."),
                      bool(ml, :LOG_BATTLE, "Battles too", "Also keep messages shown in battle.")].compact,
                     lambda { SceneManager.goto(Scene_MessageBacklog); true })
    else
      missing(l, "Message Backlog", "MessageBacklog")
    end

    setting_mod(l, :ExitLabels, "Exit Labels", "Shows where a door or path leads when you get close.") do |m| [
      bool(m, :SAME_ZONE, "Same-zone exits", "Also label exits that stay in the same zone.")] end

    if mod(:QuestTracker) && defined?(Scene_QuestTracker)
      l << Entry.new("Quest Tracker", "Covenants, tales, and what you could lose.", nil, nil,
                     [bool(mod(:QuestTracker), :ALERTS, "Warnings on the map",
                           "Show a banner when you're about to lose something.")].compact,
                     lambda { SceneManager.goto(Scene_QuestTracker); true })
    else
      missing(l, "Quest Tracker", "QuestTracker")
    end

    if mod(:BossTracker) && defined?(Scene_BossTracker)
      l << Entry.new("Boss Tracker", "Every boss: where, beaten or not, HP and weaknesses.",
                     nil, nil, [], lambda { SceneManager.goto(Scene_BossTracker); true })
    else
      missing(l, "Boss Tracker", "BossTracker")
    end

    if mod(:EndingTracker) && defined?(Scene_EndingTracker)
      l << Entry.new("Ending Tracker", "What each ending needs and what you're missing.",
                     nil, nil, [], lambda { SceneManager.goto(Scene_EndingTracker); true })
    else
      missing(l, "Ending Tracker", "EndingTracker")
    end

    if mod(:WorldMap) && defined?(Scene_WorldMap)
      l << Entry.new("World Map", "The whole game on one map, with you on it.", nil, nil,
                     [bool(mod(:WorldMap), :SHOW_ITEMS, "Chests and pickups", "Show them on the map."),
                      bool(mod(:WorldMap), :SHOW_ENDINGS, "Ending areas (spoilers)",
                           "Also show the areas of the endings.")].compact,
                     lambda { SceneManager.goto(Scene_WorldMap); true })
    else
      missing(l, "World Map", "WorldMap")
    end

    if mod(:RouteFinder) && defined?(Scene_RouteFinder)
      l << Entry.new("Route Finder", "Pick a place and be led there, exit by exit.", nil, nil,
                     [bool(mod(:RouteFinder), :SHOW_ARROW, "Arrow", "The green arrow on the map."),
                      bool(mod(:RouteFinder), :SHOW_LINE, "Line at the bottom", "Where you're going and how far it is.")].compact,
                     lambda { SceneManager.goto(Scene_RouteFinder); true })
    else
      missing(l, "Route Finder", "RouteFinder")
    end

    if mod(:ChestFinder) && defined?(Scene_ChestFinder)
      cf = mod(:ChestFinder)
      l << Entry.new("Chest Finder", "Chests and pickups still left, zone by zone.", nil, nil,
                     [bool(cf, :SHOW_MARKS, "Arrows on the map", "Arrows over chests and pickups."),
                      bool(cf, :SHOW_COUNTER, "Counter", "Show how many are left on this map."),
                      bool(cf, :SHOW_NEAREST, "Nearest one", "The counter also says how far the nearest is.")].compact,
                     lambda { SceneManager.goto(Scene_ChestFinder); true })
    else
      missing(l, "Chest Finder", "ChestFinder")
    end

    if mod(:ItemGiver) && defined?(Scene_ItemGiver)
      l << Entry.new("Item Giver", "Give yourself items.", nil, nil,
                     [bool(mod(:ItemGiver), :ALLOW_STORY_ITEMS, "Story items (risky)",
                           "Show story items too. They can skip story events.")].compact,
                     lambda { SceneManager.goto(Scene_ItemGiver); true })
    else
      missing(l, "Item Giver", "ItemGiver")
    end

    if mod(:SoulEditor) && defined?(Scene_SoulEditor)
      l << Entry.new("Soul Editor", "Add, remove or set your souls by any amount.",
                     nil, nil, [], lambda { SceneManager.goto(Scene_SoulEditor); true })
    else
      missing(l, "Soul Editor", "SoulEditor")
    end

    if mod(:BonfireTeleport) && defined?(Scene_BonfireTeleport)
      l << Entry.new("Bonfire Teleport", "Rest anywhere, or travel to a lit bonfire.",
                     nil, nil,
                     [bool(mod(:BonfireTeleport), :ALLOW_REST, "Rest here",
                           "Let the list heal you and refill flasks.")].compact, lambda { ModMenu.open_teleport })
    else
      missing(l, "Bonfire Teleport", "BonfireTeleport")
    end

    setting_mod(l, :TrapWarnings, "Trap Warnings", "Marks deadly drops and traps near you.") do |m| [
      bool(m, :SHOW_DROPS, "Deadly drops", "In red. Not with the Cheshire Cat's Ring on."),
      bool(m, :SHOW_TRAPS, "Traps", "Pendulums, blades and hidden traps."),
      cycle(m, :DISTANCE, "Distance", "How close you have to be.",
            { 3 => "3 steps", 5 => "5 steps", 8 => "8 steps", 20 => "Whole screen" })] end

    setting_mod(l, :LostSouls, "Lost Souls Marker", "Shows where you dropped your souls.") do |m| [
      bool(m, :SHOW_LINE, "Line at the bottom", "How many there are, and where."),
      bool(m, :SHOW_ARROW, "Arrow", "The blue arrow on their map."),
      (bool(m, :AUTO_GUIDE, "Guide me right away", "Route Finder starts by itself when you die.") if mod(:RouteFinder))] end

    if mod(:SenLens) && defined?(Scene_SenLens)
      l << Entry.new("SEN Lens", "Who's here at 70, 30 and 0 SEN.", nil, nil, [],
                     lambda { SceneManager.goto(Scene_SenLens); true })
    else
      missing(l, "SEN Lens", "SenLens")
    end

    setting_mod(l, :DungeonHelper, "Chaos Dungeon Helper", "Floor, depth, who's there and the way on.") do |m| [
      cycle(m, :DEPTH, "Depth", "Can the dungeon get harder as you go down?",
            { :normal => "As the game", :never => "Never rises", :always => "Always rises" }),
      bool(m, :SHOW_HERE, "Who's on this floor", "The merchant, books, Mimics and chests."),
      bool(m, :SHOW_WAY, "Way to the door", "First to the lever, then to the door.")] end

    setting_mod(l, :MansionClock, "Mansion Clock", "Time and rooms with something new, Liddell house.") do |m| [
      bool(m, :SHOW_NEW, "Rooms with something new", "What you haven't read yet, at this time of day.")] end

    if mod(:SenAnywhere) && defined?(Scene_SenAnywhere)
      l << Entry.new("SEN Anywhere", "Raise your SEN with drugs, 1,000 souls each.", nil, nil,
                     [bool(mod(:SenAnywhere), :WITHOUT_SELLER, "Without a seller",
                           "Buy before you've met one, or when they're gone.")].compact,
                     lambda { SceneManager.goto(Scene_SenAnywhere); true })
    else
      missing(l, "SEN Anywhere", "SenAnywhere")
    end

    if mod(:ShopAnywhere) && defined?(Scene_ShopAnywhere)
      l << Entry.new("Shop Anywhere", "The shops of everyone you've met.", nil, nil,
                     [bool(mod(:ShopAnywhere), :GONE_TOO, "Gone sellers too",
                           "Also from those who are gone or won't talk.")].compact,
                     lambda { SceneManager.goto(Scene_ShopAnywhere); true })
    else
      missing(l, "Shop Anywhere", "ShopAnywhere")
    end

    if mod(:LevelAnywhere) && defined?(Scene_LevelAnywhere)
      l << Entry.new("Level Up Anywhere", "Offer souls and see your new stats first.", nil, nil, [],
                     lambda { SceneManager.goto(Scene_LevelAnywhere); true })
    else
      missing(l, "Level Up Anywhere", "LevelAnywhere")
    end

    if mod(:Loadouts) && defined?(Scene_Loadouts)
      l << Entry.new("Loadouts", "Sets of gear and Techniques to swap between.", nil, nil, [],
                     lambda { SceneManager.goto(Scene_Loadouts); true })
    else
      missing(l, "Loadouts", "Loadouts")
    end

    l.each do |e|
      next unless e.available? && (e.key = hotkey_text(e.label))
      e.options = (e.options || []) + [key_option(e.label)]
    end
    l
  end

  # Tools: the menu replaces itself with the chosen screen, which then
  # returns straight to the map. Returns false when it can't open now.
  def self.open_teleport
    dest = BonfireTeleport.choices
    return false unless dest
    SceneManager.goto(Scene_BonfireTeleport)
    SceneManager.scene.prepare(dest)
    true
  end

  #--------------------------------------------------------------------------
  # * Hotkey (only while the game window is focused)
  #--------------------------------------------------------------------------
  GetAsyncKeyState    = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i')
  GetForegroundWindow = Win32API.new('user32', 'GetForegroundWindow', '', 'i')
  GAME_HWND = Win32API.new('user32', 'FindWindowA', 'pp', 'i').call('RGSS Player', 0)

  def self.poll_key
    down = (GetAsyncKeyState.call(OPEN_KEY) & 0x8000) != 0
    down &&= (GAME_HWND == 0 || GetForegroundWindow.call == GAME_HWND)
    @requested = true if down && !@was_down && SceneManager.scene.is_a?(Scene_Map)   # only on the map, so a press elsewhere isn't saved up for later
    @was_down = down
  end

  def self.requested?;    @requested;         end
  def self.clear_request; @requested = false; end
end

#==============================================================================
# ** Let the menu switch the other mods' hotkeys off
#==============================================================================
[:GodMode, :OneHitKill, :StealthMode].each do |mn|
  m = ModMenu.mod(mn)
  next unless m && m.respond_to?(:toggle)
  m.singleton_class.class_eval do
    alias_method :modmenu_toggle, :toggle
    define_method(:toggle) { modmenu_toggle if ModMenu.hotkeys? && !ModMenu.picking }
  end
end
[:ItemGiver, :SoulEditor, :BonfireTeleport, :QuestTracker, :BossTracker, :EndingTracker, :ChestFinder,
 :WorldMap, :RouteFinder, :MessageBacklog, :SenLens, :SenAnywhere, :ShopAnywhere, :LevelAnywhere,
 :EnemyWeakness, :Loadouts].each do |mn|
  m = ModMenu.mod(mn)
  next unless m && m.respond_to?(:poll_key)
  m.singleton_class.class_eval do
    alias_method :modmenu_poll_key, :poll_key
    define_method(:poll_key) { modmenu_poll_key if ModMenu.hotkeys? && !ModMenu.picking }
  end
end

ModMenu.load_keys

#==============================================================================
# ** Shared drawing for both lists
#==============================================================================
module ModMenuDraw
  ON_COLOR  = Color.new(120, 230, 120)
  OFF_COLOR = Color.new(170, 170, 170)

  def draw_state(rect, value, kind = :bool, values = nil, suffix = "")
    if kind == :key
      change_color(system_color)
      draw_text(rect, value.to_s + suffix, 2)
    elsif kind == :cycle
      change_color(system_color)
      draw_text(rect, (values[value] || value.to_s) + suffix, 2)
    else
      change_color(value ? ON_COLOR : OFF_COLOR)
      draw_text(rect, (value ? "ON" : "OFF") + suffix, 2)
    end
    change_color(normal_color)
  end
end

#==============================================================================
# ** Window_ModMenu - the mods
#==============================================================================
class Window_ModMenu < Window_Command
  include ModMenuDraw

  def initialize(entries)
    @entries = entries
    super(0, 0)
    self.x = (Graphics.width - width) / 2
  end

  def window_width;        500; end
  def visible_line_number; 13; end   # the same on every page

  # Another page.
  def entries=(list)
    @entries = list
    clear_command_list
    make_command_list
    create_contents
    self.oy = 0
    refresh
    select(0)
  end

  attr_reader :entries

  # Q/W and Page Up/Down change the page.
  def cursor_pageup;   call_handler(:page_left);  end
  def cursor_pagedown; call_handler(:page_right); end

  KEY_RIGHT = 92   # the hotkey column ends this far from the right edge (before ON/OFF)

  def make_command_list
    @entries.each_with_index { |e, i| add_command(e.label, :entry, e.available?, i) }
  end

  def entry
    @entries[current_ext] if current_data
  end

  def draw_item(index)
    e = @entries[@list[index][:ext]]
    rect = item_rect_for_text(index)
    unless e.available?
      change_color(normal_color, false)
      draw_text(rect, e.label)
      draw_text(rect, "not installed  ", 2)
      change_color(normal_color)
      return
    end
    change_color(normal_color)
    draw_text(rect, e.label)
    draw_hotkey(rect, e.key) if e.key
    if e.state
      change_color(e.state == "Now" ? ON_COLOR : system_color)
      draw_text(rect, e.state + (e.options.empty? ? "  " : " ›"), 2)
      change_color(normal_color)
    elsif e.action
      change_color(system_color)
      draw_text(rect, e.options.empty? ? "Open" : "Open ›", 2)
      change_color(normal_color)
    else
      draw_state(rect, (e.get.call rescue false), :bool, nil, e.options.empty? ? "  " : " ›")
    end
  end

  # The hotkey, smaller and dimmed; fainter still while hotkeys are off.
  def draw_hotkey(rect, key)
    contents.font.size = 18
    change_color(system_color, ModMenu.hotkeys?)
    contents.font.color.alpha = ModMenu.hotkeys? ? 200 : 90
    draw_text(rect.x, rect.y, rect.width - KEY_RIGHT, rect.height, key, 2)
    contents.font.size = Font.default_size
    change_color(normal_color)
  end

  def update_help
    e = entry
    return @help_window.set_text("") unless e
    extra = (!e.available? || e.options.empty?) ? "" : "   (→ options)"
    @help_window.set_text(e.help + extra)
  end

  # → or Shift opens the options of the selected mod
  def process_handling
    return unless open? && active
    if entry && entry.available? && !entry.options.empty? && (Input.trigger?(:RIGHT) || Input.trigger?(:A))
      Sound.play_ok
      deactivate
      call_handler(:options)
      return
    end
    super
  end

  def cursor_right(wrap = false); end   # → is used for options
end

#==============================================================================
# ** Window_ModOptions - one mod's options
#==============================================================================
class Window_ModOptions < Window_Command
  include ModMenuDraw

  def initialize(x, y)
    @options = []
    super(x, y)
    self.openness = 0
    deactivate
  end

  def window_width;        400; end
  def visible_line_number; [[@options.size, 1].max, 8].min; end

  def setup(entry)
    @options = entry.options
    self.height = window_height
    refresh
    select(0)
    open
    activate
  end

  def make_command_list
    @options.each_with_index { |o, i| add_command(o.label, :option, true, i) }
  end

  def option
    @options[current_ext] if current_data
  end

  def draw_item(index)
    o = @options[@list[index][:ext]]
    rect = item_rect_for_text(index)
    change_color(normal_color)
    draw_text(rect, o.label)
    draw_state(rect, (o.get.call rescue nil), o.kind, o.values) unless o.kind == :do
  end

  def update_help
    @help_window.set_text(option ? option.help : "")
  end

  def cursor_left(wrap = false); end
end

#==============================================================================
# ** Window_ModPages - the groups at the top
#==============================================================================
class Window_ModPages < Window_Base
  def initialize(y, names)
    super(0, y, Graphics.width, fitting_height(1))
    @names = names
  end

  def page=(at)
    contents.clear
    w = contents.width / @names.size
    @names.each_with_index do |n, i|
      contents.fill_rect(i * w + 2, 1, w - 4, line_height - 2, Color.new(255, 255, 255, 50)) if i == at
      change_color(i == at ? normal_color : system_color, i == at)
      draw_text(i * w, 0, w, line_height, n, 1)
    end
    change_color(normal_color)
  end
end

#==============================================================================
# ** Scene_ModMenu
#==============================================================================
class Scene_ModMenu < Scene_MenuBase
  LAST = [0]   # the page you were on

  def start
    super
    @help_window = Window_Help.new(1)
    @help_window.height = @help_window.fitting_height(1)   # other scripts enlarge it
    @help_window.create_contents
    @help_window.viewport = @viewport
    @help_window.y = Graphics.height - @help_window.height
    @title = Window_Base.new(0, 0, Graphics.width, 48)
    @title.draw_text(0, 0, @title.contents.width, @title.line_height,
                     "Enter: on/off    →: options    Q/W: group    Esc: close", 1)
    @all   = ModMenu.entries
    @names = ["All"] + ModMenu::GROUPS.map { |n, _| n } + ["Presets"]
    @page  = LAST[0]
    @pages = Window_ModPages.new(@title.height, @names)
    @pages.page = @page
    @list = Window_ModMenu.new(page_entries)
    @list.y = @pages.y + @pages.height
    @list.height = [@list.height, @help_window.y - @list.y].min
    @list.help_window = @help_window
    @list.set_handler(:entry,   method(:on_entry))
    @list.set_handler(:options, method(:on_options))
    @list.set_handler(:page_left,  lambda { turn(-1) })
    @list.set_handler(:page_right, lambda { turn(1) })
    @list.set_handler(:cancel,  method(:return_scene))
    @options = Window_ModOptions.new(0, 0)
    @options.help_window = @help_window
    @options.set_handler(:option, method(:on_option))
    @options.set_handler(:cancel, method(:on_options_close))
  end

  def terminate
    super
    ModMenu.picking = nil
    @title.dispose
    @pages.dispose
  end

  def page_entries
    return ModMenu.presets(@all) if presets?
    return @all if @page == 0
    ModMenu::GROUPS[@page - 1][1].map { |n| @all.find { |e| e.label == n } }.compact
  end

  def presets?; @page == @names.size - 1; end

  def turn(by)
    Sound.play_cursor
    @page = LAST[0] = (@page + by) % @names.size
    @pages.page = @page
    @list.entries = page_entries
  end

  # The presets again, after one was used or saved.
  def renew(text)
    at = @list.index
    @list.entries = page_entries
    @list.select([at, @list.item_max - 1].min)
    @help_window.set_text(text)
  end

  def on_entry
    e = @list.entry
    unless e && e.available?          # not installed: never touch settings
      Sound.play_buzzer
      return @list.activate
    end
    if presets?
      renew(e.action.call)
      @list.activate
    elsif e.action
      ok = e.action.call
      unless ok
        Sound.play_buzzer
        @list.activate
      end
    else
      e.set.call(!(e.get.call rescue false))
      $game_map.need_refresh = true if $game_map
      e.label == "Hotkeys" ? @list.refresh : @list.redraw_current_item   # every row's key dims or brightens
      @list.activate
    end
  end

  def on_options
    e = @list.entry
    return @list.activate unless e && e.available? && !e.options.empty?
    @options.setup(e)
    @options.x = (Graphics.width - @options.width) / 2
    @options.y = [[@list.y + @list.cursor_rect.y + 24, @help_window.y - @options.height].min, @title.height].max
    @options.z = @list.z + 10
  end

  def on_option
    o = @options.option
    if o.kind == :do
      text = o.set.call
      @all.each { |e| e.key = ModMenu.hotkey_text(e.label) if e.key }
      on_options_close
      return renew(text)
    elsif o.kind == :key
      return pick_key(o)
    elsif o.kind == :cycle
      keys = o.values.keys
      cur = o.get.call
      o.set.call(keys[(keys.index(cur).to_i + 1) % keys.size])
    else
      o.set.call(!o.get.call)
    end
    $game_map.need_refresh = true if $game_map
    @options.redraw_current_item
    @options.activate
  end

  # Wait until Enter is let go, take the next key, and wait until that one
  # is let go too, so it doesn't do anything yet.
  def pick_key(option)
    ModMenu.picking = :let_go
    @key_option = option
    @options.deactivate
    @help_window.set_text("Press a key.  Esc: cancel   Backspace: first key")
  end

  def update
    super
    return unless ModMenu.picking
    key = ModMenu.held_key
    case ModMenu.picking
    when :let_go then ModMenu.picking = :press unless key
    when :press
      return unless key
      text = @options.option.help
      if key == 0x08 || ModMenu::FREE_KEYS.include?(key)
        text = @key_option.set.call(key == 0x08 ? nil : key)
        text =~ /already/ ? Sound.play_buzzer : Sound.play_ok
      elsif key != 0x1B
        text = "The game uses that key itself."
        Sound.play_buzzer
      end
      ModMenu.picking = :done
      @options.redraw_current_item
      @list.entry.key = ModMenu.hotkey_text(@list.entry.label)
      @help_window.set_text(text)
    when :done
      return if key
      ModMenu.picking = nil
      @options.activate
    end
  end

  def on_options_close
    @options.close
    @options.deactivate
    @list.redraw_current_item
    @list.activate
    @list.update_help
  end
end

#==============================================================================
# ** Hooks: poll the key, open the menu on the map
#==============================================================================
class << Input
  alias modmenu_input_update update
  def update
    modmenu_input_update
    ModMenu.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias modmenu_update update
  def update
    modmenu_update
    modmenu_check_open
  end

  def modmenu_check_open
    return unless ModMenu.requested?
    return ModMenu.clear_request if scene_changing?
    if $game_map.interpreter.running? || $game_message.busy?
      ModMenu.clear_request          # not during cutscenes / events
      return
    end
    return if $game_player.moving?   # wait until the step finishes
    ModMenu.clear_request
    Sound.play_ok
    SceneManager.call(Scene_ModMenu)
  end
end
