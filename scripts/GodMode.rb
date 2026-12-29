#==============================================================================
# ** God Mode                                 BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    - Protected characters never lose HP to enemies, poison/bleed/burn
#      ticks, damage floors, reflected spells and so on. Healing still works.
#    - Enemy MP and TP damage and drain is blocked (your own skill costs
#      still apply).
#    - Debuffs (ATK down, DEF down...) never land.
#    - Every state an enemy tries to put on you is blocked, instant death
#      included, plus a list of harmful states from any other source.
#    - Protected characters can never be knocked out.
#    - Deadly drops put you back where you were standing, and pendulums
#      can't hurt you. Set SAFE_FALLS to false to die from them as normal.
#
#  GOOD TO KNOW
#    - You can't lose a battle while it's on, so anything the game only
#      shows after a lost battle won't happen.
#    - Damage from traps on the map is blocked too. Deaths that belong to
#      the story, or that you choose yourself, still happen.
#    - Madness from your own items still works: you get its attack bonus
#      and don't lose HP. Enemies can't give it to you.
#
#  CONTROLS
#    Press F7 anywhere to switch it on or off. A banner shows GOD MODE
#    ENABLED / DISABLED for a couple of seconds. The setting is remembered
#    between sessions (in ModToggles.dat). Turning it on also clears
#    harmful states and debuffs you already have.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module GodMode
  #============================================================================
  # SETTINGS  (the Mod Menu can also change most of these in-game)
  #============================================================================

  TOGGLE_KEY    = :F7   # on/off key (:F7 or :F8); F5, F6 and F9 belong to the game
  START_ENABLED = true  # on or off the very first time; later your choice is kept
  SHOW_BANNER   = true  # show the on/off banner
  ACTOR_IDS     = []    # who's protected; [] = everyone in the party, summons included

  # Protection
  BLOCK_MP_DAMAGE       = true   # block enemy MP damage and drain
  BLOCK_TP_DAMAGE       = true   # block enemy TP damage and drain
  SAFE_FALLS            = true   # survive deadly drops and pendulums on the map

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # Shift held? (Shift+key combos belong to other mods)
  SHIFT_STATE = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i')
  def self.shift_held?
    (SHIFT_STATE.call(0x10) & 0x8000) != 0
  rescue
    false
  end

  # The key is one of RPG Maker's (:F7) or a Windows key code (0x48 = H).
  def self.key_pressed?
    key = TOGGLE_KEY
    return Input.trigger?(key) if key.is_a?(Symbol)
    @foreground ||= Win32API.new('user32', 'GetForegroundWindow', '', 'i')
    @window     ||= Win32API.new('user32', 'FindWindowA', 'pp', 'i').call('RGSS Player', 0)
    down = (SHIFT_STATE.call(key) & 0x8000) != 0 && (@window == 0 || @foreground.call == @window)
    was, @key_down = @key_down, down
    down && !was
  rescue
    false
  end

  # Harmful states blocked no matter where they come from (enemy-inflicted
  # states are blocked anyway). Remove an ID to let that state through.
  ALWAYS_BLOCK_STATES = [
    2, 3, 4,             # Poison, Deadly Poison, Virulent Poison
    5,                   # Oiled (more Fire damage)
    6, 149,              # Sleep, Deep Sleep
    7, 8,                # Hard Break Vulnerable, Break Vulnerable
    12,                  # Hollow (less max HP, from dying)
    13,                  # Stun
    17,                  # Silence
    26,                  # Bleeding
    29,                  # Burning
    30,                  # Mud (you miss more)
    55, 61,              # Weakness (no HP recovery), Frailty (more damage taken)
    56,                  # Fear
    63, 64,              # Decelerate, Death Sentence
    78, 131,             # Malice, Jabberwock Wickedness (lose MP every turn)
    79,                  # Curse (half of every stat)
    137, 138, 139, 140,  # Flame, Thunder, Light, Dark RES Down
    143,                 # Lingering Flame
    155,                 # Vomit
    156, 157, 165, 197,  # Restraint, Gravity, Dislegging, Blow Away
    159, 160, 196,       # Nurses, Heavenly Beast and Windless Domain
    162, 163,            # Frostbite, Laceration
    167, 194,            # WoF Present, Angel's Verdict (you die when they run out)
    198,                 # Paralysis
    200, 201,            # Sho Domain, Lindamea Domain
    211, 212, 241,       # Unis, Leiden and No Face Domain
    215, 216, 217, 218, 219, 220,   # Gradual Drop
    224,                 # Time Stop
    225, 226, 227, 228,  # Vicious Domain
    229, 230, 231, 232, 233, 234,   # Lion and Unicorn
    235, 236, 237, 238, 239, 240,   # White Prison Domain
    248, 249,            # Queen Alice and Grand Guignol Domain
  ]

  def self.protects?(battler)
    return false unless enabled? && battler && battler.actor?
    ACTOR_IDS.empty? || ACTOR_IDS.include?(battler.id)
  end

  #--------------------------------------------------------------------------
  # * Deaths on the map
  #--------------------------------------------------------------------------
  MAP_DEATH = 53           # common event: you die on the map
  TRAP_HIT  = [56, 282]    # common events: at 1 HP, that trap killed you
  PENDULUM  = 94           # switch: a pendulum has hit you

  def self.safe_falls?
    protects?($game_party.leader) && opt(:SAFE_FALLS)
  end

  # Does touching this lead straight to your death? Not if you're asked first.
  def self.deadly?(list)
    list && list.any? { |c| c.code == 117 && c.parameters[0] == MAP_DEATH } && list.none? { |c| c.code == 102 }
  end

  def self.pendulum?(list)
    list && list.any? { |c| c.code == 121 && c.parameters == [PENDULUM, PENDULUM, 0] }
  end

  # The last place you stood that wasn't a drop: [map, x, y, direction]
  def self.remember_place(player)
    here = [$game_map.map_id, player.x, player.y]
    return @place[3] = player.direction if @place && @place[0, 3] == here
    return if $game_map.events_xy(player.x, player.y).any? { |ev| deadly?(ev.list) }
    @place = here << player.direction
  end

  def self.place
    @place if @place && @place[0] == $game_map.map_id
  end

  #--------------------------------------------------------------------------
  # * On/off state (saved in ModToggles.dat)
  #--------------------------------------------------------------------------
  SAVE_FILE = "ModToggles.dat"
  SAVE_KEY  = :god_mode

  def self.enabled?
    @enabled = load_setting if @enabled.nil?
    @enabled
  end

  def self.load_setting
    data = File.exist?(SAVE_FILE) ? load_data(SAVE_FILE) : {}
    data.key?(SAVE_KEY) ? data[SAVE_KEY] : START_ENABLED
  rescue
    START_ENABLED
  end

  def self.save_setting
    data = (File.exist?(SAVE_FILE) ? load_data(SAVE_FILE) : {}) rescue {}
    data = {} unless data.is_a?(Hash)
    data[SAVE_KEY] = @enabled
    save_data(data, SAVE_FILE)
  rescue
    # folder not writable: setting just won't be remembered
  end

  def self.set(on)
    @enabled = !!on
    save_setting
    cleanse_party if @enabled
    if GodMode.opt(:SHOW_BANNER)
      GodModeBanner.show(@enabled ? "GOD MODE ENABLED" : "GOD MODE DISABLED",
                         @enabled ? Color.new(255, 211, 77) : Color.new(192, 192, 192))
    end
    Sound.play_ok rescue nil
  end

  def self.toggle
    set(!enabled?)
  end

  # Remove harmful states and debuffs the party already has.
  def self.cleanse_party
    return unless $game_party
    $game_party.members.each do |actor|
      next unless protects?(actor)
      actor.states.each do |st|
        actor.remove_state(st.id) if ALWAYS_BLOCK_STATES.include?(st.id)
      end
      8.times { |i| actor.remove_buff(i) if actor.debuff?(i) }
      actor.refresh
    end
  end
end

#==============================================================================
# ** Game_Battler
#==============================================================================
class Game_Battler < Game_BattlerBase
  #--------------------------------------------------------------------------
  # * Apply an action to us: remember the attacker, and afterwards undo any
  #   HP/MP/TP loss that slipped through (e.g. magic shield edits @hp
  #   directly).
  #--------------------------------------------------------------------------
  alias godmode_item_apply item_apply
  def item_apply(user, item)
    protect = GodMode.protects?(self)
    old_hp, old_mp, old_tp = @hp, @mp, @tp
    @godmode_attacker = user
    godmode_item_apply(user, item)
    if protect
      @hp = old_hp if @hp < old_hp
      if user && user.enemy?
        @mp = old_mp if GodMode.opt(:BLOCK_MP_DAMAGE) && @mp < old_mp
        @tp = old_tp if GodMode.opt(:BLOCK_TP_DAMAGE) && @tp < old_tp
      end
    end
  ensure
    @godmode_attacker = nil
  end
  #--------------------------------------------------------------------------
  # * Zero out incoming damage numbers (healing still works)
  #--------------------------------------------------------------------------
  alias godmode_make_damage_value make_damage_value
  def make_damage_value(user, item)
    godmode_make_damage_value(user, item)
    return unless GodMode.protects?(self)
    if @result.hp_damage > 0
      @result.hp_damage = 0
      @result.hp_drain  = 0
    end
    if GodMode.opt(:BLOCK_MP_DAMAGE) && @result.mp_damage > 0
      @result.mp_damage = 0
      @result.mp_drain  = 0
    end
    if GodMode.opt(:BLOCK_TP_DAMAGE) && @result.tp_damage > 0
      @result.tp_damage = 0
      @result.tp_drain  = 0 if @result.respond_to?(:tp_drain=)
    end
  end
  #--------------------------------------------------------------------------
  # * Slip damage (poison, burn, bleed) shows/does nothing
  #--------------------------------------------------------------------------
  alias godmode_regenerate_hp regenerate_hp
  def regenerate_hp
    godmode_regenerate_hp
    if GodMode.protects?(self) && @result.hp_damage > 0
      @result.hp_damage = 0
    end
  end
  #--------------------------------------------------------------------------
  # * Block debuffs
  #--------------------------------------------------------------------------
  alias godmode_add_debuff add_debuff
  def add_debuff(param_id, turns)
    return if GodMode.protects?(self)
    godmode_add_debuff(param_id, turns)
  end
  #--------------------------------------------------------------------------
  # * Block knockout, enemy-inflicted states, and listed harmful states
  #--------------------------------------------------------------------------
  def godmode_block_state?(state_id)
    return false unless GodMode.protects?(self)
    return true if state_id == death_state_id
    return true if GodMode::ALWAYS_BLOCK_STATES.include?(state_id)
    return true if @godmode_attacker && @godmode_attacker.enemy?
    false
  end

  alias godmode_add_state add_state
  def add_state(state_id)
    return if godmode_block_state?(state_id)
    godmode_add_state(state_id)
  end

  alias godmode_add_new_state add_new_state
  def add_new_state(state_id)
    return if godmode_block_state?(state_id)
    godmode_add_new_state(state_id)
  end
end

#==============================================================================
# ** Game_Actor
#==============================================================================
class Game_Actor < Game_Battler
  #--------------------------------------------------------------------------
  # * Catch-all: HP can never go down (events, traps, other scripts)
  #--------------------------------------------------------------------------
  alias godmode_hp_set hp=
  def hp=(value)
    if GodMode.protects?(self) && @hp && value < @hp
      value = @hp
    end
    godmode_hp_set(value)
  end
  #--------------------------------------------------------------------------
  # * No damage-floor damage or screen flash
  #--------------------------------------------------------------------------
  alias godmode_execute_floor_damage execute_floor_damage
  def execute_floor_damage
    return if GodMode.protects?(self)
    godmode_execute_floor_damage
  end
end

#==============================================================================
# ** Deadly drops, pendulums and traps on the map
#==============================================================================
class Game_Player < Game_Character
  alias godmode_player_update update
  def update
    godmode_player_update
    return if moving? || jumping? || transfer? || move_route_forcing || $game_map.interpreter.running?
    GodMode.remember_place(self)
  end
end

class Game_Event < Game_Character
  #--------------------------------------------------------------------------
  # * Pendulums don't do anything to you
  #--------------------------------------------------------------------------
  alias godmode_start start
  def start
    return if GodMode.pendulum?(@list) && GodMode.safe_falls?
    godmode_start
  end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Common Event: when it's your death, stop there instead
  #--------------------------------------------------------------------------
  alias godmode_command_117 command_117
  def command_117
    if @params[0] == GodMode::MAP_DEATH
      # A trap that didn't take any HP only "killed" you because you had 1.
      trap = GodMode::TRAP_HIT.any? { |id| $data_common_events[id] && $data_common_events[id].list.equal?(@list) }
      return @index = @list.size if trap && GodMode.protects?($game_party.leader)
      return godmode_climb_back  if !trap && GodMode.deadly?(@list) && GodMode.safe_falls? && GodMode.place
    end
    godmode_command_117
  end

  # You've fallen: back to where you were standing, and the event ends here.
  def godmode_climb_back
    _, x, y, direction = GodMode.place
    screen = $game_map.screen
    screen.start_fadeout(15)
    wait(15)
    $game_player.moveto(x, y)
    $game_player.set_direction(direction)
    $game_player.make_encounter_count
    screen.start_fadein(15)
    wait(15)
    @index = @list.size
  end
end

#==============================================================================
# ** GodModeBanner - pop-up that fades out after ~2.5 seconds
#==============================================================================
module GodModeBanner
  WIDTH  = 420
  HEIGHT = 44
  Y      = 60
  FRAMES = 150

  def self.show(text, color)
    @text, @color, @timer = text, color, FRAMES
    @drawn = false
  end

  def self.update
    return unless @timer && @timer > 0
    if @sprite.nil? || @sprite.disposed?
      @sprite = Sprite.new
      @sprite.bitmap = Bitmap.new(WIDTH, HEIGHT)
      @sprite.z = 10000
      @drawn = false
    end
    unless @drawn
      b = @sprite.bitmap
      b.clear
      b.fill_rect(0, 0, WIDTH, HEIGHT, Color.new(0, 0, 0, 180))
      b.font.size = 26
      b.font.bold = true
      b.font.outline = true
      b.font.out_color = Color.new(0, 0, 0, 230)
      b.font.color = @color
      b.draw_text(0, 0, WIDTH, HEIGHT, @text, 1)
      @sprite.x = (Graphics.width - WIDTH) / 2
      @sprite.y = Y
      @drawn = true
    end
    @timer -= 1
    @sprite.opacity = [255, @timer * 9].min
    @sprite.visible = @timer > 0
  end
end

#==============================================================================
# ** Hooks: check the key every input frame, draw the banner every frame
#==============================================================================
class << Input
  alias godmode_input_update update
  def update
    godmode_input_update
    GodMode.toggle if GodMode.key_pressed? && !GodMode.shift_held?   # Shift+key belongs to another mod
  end
end

class << Graphics
  alias godmode_graphics_update update
  def update
    GodModeBanner.update rescue nil
    godmode_graphics_update
  end
end
