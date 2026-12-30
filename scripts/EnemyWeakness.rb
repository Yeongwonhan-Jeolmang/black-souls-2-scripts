#==============================================================================
# ** Enemy Weaknesses                         BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Shows what an enemy is weak to, resists and is immune to, at the top
#    of the screen, while you pick a target. Move between the enemies and it
#    changes with them.
#
#    Before that, while you choose what to do, press I to look at the
#    enemies one by one. After the last one it closes again.
#
#    In the skill list, "Weak" stands next to your skills that hit a
#    weakness. "Weak 2" means of two of the enemies, not all of them.
#
#    When an enemy is charging a big attack, a line tells you to use Break
#    now, while it works. It also says when Break wouldn't work on that
#    attack, and when an enemy is guarding or waiting to counter.
#
#  GOOD TO KNOW
#    - "Fire x2" means fire does twice the damage, "Holy x0.5" half.
#    - After the statuses is how likely they are to work compared with
#      usual, if that's not 100%. Luck and the skill itself still count.
#    - It's what counts right now, so an enemy that changes form or puts up
#      a protection shows its new numbers.
#    - Break almost never works on an enemy that isn't charging, guarding or
#      countering. The line only comes up when it does, with the chance if
#      it's not certain.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module EnemyWeakness
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED   = true
  ON_TARGET = true   # show it while you pick a target
  IN_LIST   = true   # mark the skills that hit a weakness in the skill list
  STATUSES  = true   # also show poison, sleep and so on
  ALERT     = true   # say when an enemy is charging, and whether to use Break
  OPEN_KEY  = 0x49   # I

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # The last ones are for attacks that do more to certain enemies, or to one
  # that's asleep, bleeding, stunned or poisoned right now.
  ELEMENTS = { 1 => "Physical", 3 => "Fire", 4 => "Ice", 5 => "Lightning", 9 => "Light", 10 => "Dark",
               13 => "Beast-slaying", 14 => "Jabberwock-slaying", 19 => "Rapiers",
               8 => "Sleep-striking", 11 => "Bleed-striking", 15 => "Stun-striking", 16 => "Helpless-striking",
               18 => "Poison-striking" }
  STATES   = { 1 => "Instant death", 2 => "Poison", 3 => "Deadly Poison", 5 => "Oiled", 6 => "Sleep",
               7 => "Hard Break", 8 => "Break", 13 => "Stun", 17 => "Silence", 26 => "Bleeding", 29 => "Burning",
               55 => "Weakness", 56 => "Fear", 61 => "Frailty", 162 => "Frostbite", 163 => "Laceration" }

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # Statuses an enemy has while it's gathering power for something big, and the
  # switch some of those attacks wait for.
  CHARGES       = [31, 32, 33, 34, 35, 36, 50, 51, 136, 213]
  CHARGE_SWITCH = 24

  # Is its next move the big one? The attack itself waits for the status or
  # for the switch.
  def self.charging?(enemy)
    on = CHARGES.select { |s| enemy.state?(s) }
    return false if on.empty? || !enemy.movable?
    enemy.enemy.actions.any? do |a|
      (a.condition_type == 4 && on.include?(a.condition_param1)) ||
        (a.condition_type == 6 && a.condition_param1 == CHARGE_SWITCH && $game_switches[CHARGE_SWITCH])
    end
  end

  OPENINGS = { 9 => "is guarding", 20 => "will counter", 251 => "will counter", 252 => "will counter" }
  BREAKS   = [7, 8]    # what Break does to it: Vulnerable

  # The chance that this skill breaks the enemy, as things are now.
  def self.break_chance(user, skill, enemy)
    skill.effects.select { |e| e.code == 21 && BREAKS.include?(e.data_id) }.map { |e|
      enemy.state_resist?(e.data_id) ? 0.0 : [e.value1 * enemy.state_rate(e.data_id) * enemy.luk_effect_rate(user), 1.0].min
    }.max || 0.0
  end

  # The skill to break it with: plain Break if you can use it.
  def self.break_skill(user, enemy)
    list = user.usable_skills.select { |s| s.for_opponent? && break_chance(user, s, enemy) >= 0.5 }
    list.find { |s| s.name == "Break" } || list[0]
  end

  # [text, colour], or nil when there's nothing to say.
  def self.alert(user)
    foes = $game_troop.alive_members.select { |e| e.movable? }
    big  = foes.select { |e| charging?(e) }
    unless big.empty?
      # The one Break works on comes first.
      foe   = big.find { |e| break_skill(user, e) } || big[0]
      skill = break_skill(user, foe)
      more  = big.size > 1 ? " (#{big.size} of them)" : ""
      return ["#{foe.name} is charging#{more}: use #{skill.name} now!#{odds(user, skill, foe)}", :now] if skill
      can = foe.state_rate(8) >= 0.5 && !foe.state_resist?(8)
      return ["#{foe.name} is charging#{more}! #{can ? "You can't use Break right now" : "Break won't work on this one"}", :bad]
    end
    foe = foes.find { |e| OPENINGS.keys.any? { |s| e.state?(s) } && break_skill(user, e) }
    return nil unless foe
    skill = break_skill(user, foe)
    ["#{foe.name} #{OPENINGS.find { |s, _| foe.state?(s) }[1]}: #{skill.name} opens it up#{odds(user, skill, foe)}", :good]
  end

  def self.odds(user, skill, foe)
    pct = (break_chance(user, skill, foe) * 100).round
    pct >= 100 ? "" : " (#{pct}%)"
  end

  # For the corner of the box while you aim at it.
  def self.hint(user, enemy)
    return "" unless opt(:ALERT) && user
    return break_skill(user, enemy) ? "Charging: Break now!" : "Charging!" if charging?(enemy)
    OPENINGS.any? { |s, _| enemy.state?(s) } && break_skill(user, enemy) ? "Break works now" : ""
  end

  # ["Fire", 2.0] for every element
  def self.elements(enemy)
    ELEMENTS.map { |id, name| [name, enemy.element_rate(id)] }
  end

  def self.states(enemy)
    STATES.map do |id, name|
      rate = enemy.state_resist?(id) ? 0.0 : enemy.state_rate(id)
      # Break is a hundred times likelier than certain while it's charging.
      [name, BREAKS.include?(id) ? [rate, 1.0].min : rate]
    end
  end

  # How many of the enemies now are weak to this skill.
  def self.weak_count(user, skill)
    return 0 unless user && skill && skill.for_opponent? && skill.damage.to_hp? && !skill.damage.recover?
    $game_troop.alive_members.count { |e| e.item_element_rate(user, skill) > 1.0 }
  end

  # What it depends on.
  def self.foes_now
    [opt(:ENABLED) && opt(:IN_LIST)] + $game_troop.alive_members.map { |e| [e.index, e.enemy_id, e.states.map { |s| s.id }] }
  end

  def self.times(rate)
    r = (rate * 100).round / 100.0
    "x" + (r == r.to_i ? r.to_i.to_s : r.to_s)
  end

  # Lines of [label, text, colour]
  def self.lines(enemy)
    el = elements(enemy)
    l  = [["Weak to",   el.select { |_, r| r > 1.0 }.map { |n, r| "#{n} #{times(r)}" }, :good],
          ["Resists",   el.select { |_, r| r > 0.0 && r < 1.0 }.map { |n, r| "#{n} #{times(r)}" }, :bad],
          ["Immune to", el.select { |_, r| r <= 0.0 }.map { |n, _| n }, :bad]]
    l = l.map { |label, names, colour| [label, names.empty? ? "Nothing" : names.join(", "), names.empty? ? :none : colour] }
    l << states_line(enemy) if opt(:STATUSES)
    l
  end

  # The shorter way to say it: what works, or what doesn't.
  def self.states_line(enemy)
    works, not_ = states(enemy).partition { |_, r| r > 0.0 }
    return ["Statuses", "Immune to all", :bad] if works.empty?
    part = works.map { |n, r| (r - 1.0).abs < 0.005 ? n : "#{n} #{(r * 100).round}%" }
    return ["Statuses", "All work" + odd(works), :good] if not_.empty?
    return ["Statuses", "Only #{part.join(', ')}", :none] if works.size <= not_.size
    ["Statuses", "All but #{not_.map { |n, _| n }.join(', ')}" + odd(works), :none]
  end

  # The chances that aren't 100%. The most common one is only said once.
  def self.odd(works)
    rates = works.map { |n, r| [n, (r * 100).round] }
    usual = rates.group_by { |_, r| r }.values.max_by { |g| g.size }[0][1]
    odd   = rates.reject { |_, r| r == usual }.group_by { |_, r| r }.sort_by { |r, _| -r }
    odd   = odd.map { |r, g| "#{r}%: #{g.map { |n, _| n }.join(', ')}" }
    odd << "#{odd.empty? ? 'each' : 'the rest'} #{usual}%" if usual != 100
    odd.empty? ? "" : " (#{odd.join('; ')})"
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
    @requested = true if down && !@was_down && SceneManager.scene.is_a?(Scene_Battle)
    @was_down = down
  end

  def self.requested?;    @requested;         end
  def self.clear_request; @requested = false; end
end

class Window_EnemyWeakness < Window_Base
  LINE = 20
  GOOD = Color.new(130, 230, 130)
  BAD  = Color.new(255, 150, 130)

  attr_reader :enemy

  def initialize
    super(0, 0, Graphics.width, LINE * 5 + standard_padding * 2)
    self.z = 150             # over the skill list, which stays open while you aim
    self.back_opacity = 230
    self.visible = false
  end

  # Redraws only when something changed.
  def show_enemy(enemy, hint)
    now = [enemy.object_id, enemy.name, hint, EnemyWeakness.lines(enemy)]
    unless now == @shown
      @shown = now
      draw(enemy, hint, now[3])
    end
    @enemy = enemy
    self.visible = true
  end

  def put_away
    @enemy = nil
    self.visible = false
  end

  def draw(enemy, hint, lines)
    contents.clear
    contents.font.size = 18
    change_color(system_color)
    draw_text(0, 0, 450, LINE, enemy.name)
    change_color(normal_color, false)
    draw_text(450, 0, contents.width - 450, LINE, hint, 2)
    lines.each_with_index do |(label, text, colour), i|
      y = (i + 1) * LINE
      contents.font.size = 18
      change_color(system_color)
      draw_text(0, y, 98, LINE, label)
      change_color(colour == :good ? GOOD : colour == :bad ? BAD : normal_color)
      room = contents.width - 104
      contents.font.size -= 1 while contents.font.size > 12 && text_size(text).width > room
      draw_text(104, y, room, LINE, text)
    end
    change_color(normal_color)
  end
end

#==============================================================================
# ** The line that says to use Break
#==============================================================================
class Window_BreakAlert < Window_Base
  COLORS = { :now => Color.new(255, 225, 90), :bad => Color.new(255, 150, 130), :good => Color.new(130, 230, 130) }

  def initialize
    super(0, 0, Graphics.width, 20 + standard_padding * 2)
    self.z = 149
    self.back_opacity = 220
    self.visible = false
  end

  def standard_padding; 8; end

  def show_alert(alert, y)
    self.y = y
    self.visible = true
    return if alert == @shown
    @shown = alert
    contents.clear
    contents.font.size = 18
    contents.font.size -= 1 while contents.font.size > 12 && text_size(alert[0]).width > contents.width - 8
    change_color(COLORS[alert[1]])
    draw_text(4, 0, contents.width - 8, 20, alert[0])
    change_color(normal_color)
  end
end

#==============================================================================
# ** The skill list: "Weak" next to what hits a weakness
#==============================================================================
class Window_BattleSkill < Window_SkillList
  WEAK = Color.new(130, 230, 130)

  # The list is only drawn when it opens, so the marks have to be up to date.
  alias enemyweakness_show show
  def show
    if @actor && @enemyweakness_foes != EnemyWeakness.foes_now
      refresh
    end
    enemyweakness_show
  end

  def refresh
    super
    @enemyweakness_foes = EnemyWeakness.foes_now
  end

  def draw_item(index)
    super
    skill = @data[index]
    return unless skill && $game_party.in_battle && EnemyWeakness.opt(:ENABLED) && EnemyWeakness.opt(:IN_LIST)
    n = EnemyWeakness.weak_count(@actor, skill)
    return if n == 0
    rect = item_rect(index)
    size = contents.font.size
    contents.font.size = 16
    change_color(WEAK, enable?(skill))
    text = n == $game_troop.alive_members.size ? "Weak" : "Weak #{n}"
    draw_text(rect.x + rect.width - 100, rect.y, 58, line_height, text, 2)   # left of the cost
    contents.font.size = size
    change_color(normal_color)
  end
end

class Scene_Battle < Scene_Base
  alias enemyweakness_create_all_windows create_all_windows
  def create_all_windows
    enemyweakness_create_all_windows
    @enemyweakness_window = Window_EnemyWeakness.new
    @breakalert_window    = Window_BreakAlert.new
  end

  alias enemyweakness_update_basic update_basic
  def update_basic
    enemyweakness_update_basic
    enemyweakness_refresh
    enemyweakness_alert
  end

  # While you choose what to do, below the Turn Order mod if you have it.
  def enemyweakness_alert
    w = @breakalert_window
    return if w.nil? || w.disposed?
    user = BattleManager.actor
    choosing = user && [@party_command_window, @actor_command_window].any? { |c| c && c.active && c.open? }
    unless choosing && !@enemyweakness_window.visible && EnemyWeakness.opt(:ENABLED) && EnemyWeakness.opt(:ALERT)
      @enemyweakness_seen = nil
      return w.visible = false
    end
    now = [user] + $game_troop.alive_members.map { |e| [e, e.states.map { |s| s.id }] } + [user.mp, user.tp, user.states.map { |s| s.id }]
    unless now == @enemyweakness_seen
      @enemyweakness_seen = now
      @enemyweakness_say  = EnemyWeakness.alert(user)
    end
    return w.visible = false unless @enemyweakness_say
    other = @turnorder_window
    w.show_alert(@enemyweakness_say, other && !other.disposed? && other.visible ? other.y + other.height : 0)
  end

  def enemyweakness_refresh
    return unless @enemyweakness_window && !@enemyweakness_window.disposed?
    pressed = EnemyWeakness.requested?
    EnemyWeakness.clear_request
    foes = $game_troop.alive_members
    if !EnemyWeakness.opt(:ENABLED) || foes.empty?
      @enemyweakness_at = nil
    elsif @enemy_window.active
      foe = @enemy_window.enemy
      return @enemyweakness_window.show_enemy(foe, EnemyWeakness.hint(BattleManager.actor, foe)) if foe && EnemyWeakness.opt(:ON_TARGET)
    elsif enemyweakness_choosing?
      if pressed
        Sound.play_cursor
        @enemyweakness_at = @enemyweakness_at ? @enemyweakness_at + 1 : 0
        @enemyweakness_at = nil if @enemyweakness_at >= foes.size
      end
      if @enemyweakness_at
        at = [@enemyweakness_at, foes.size - 1].min
        return @enemyweakness_window.show_enemy(foes[at], "#{at + 1}/#{foes.size}   I: #{at + 1 < foes.size ? 'next' : 'close'}")
      end
    else
      @enemyweakness_at = nil
    end
    @enemyweakness_window.put_away
  end

  def enemyweakness_choosing?
    [@party_command_window, @actor_command_window, @skill_window, @item_window].any? { |w| w && w.active && w.open? }
  end
end

#==============================================================================
# ** Hotkey
#==============================================================================
class << Input
  alias enemyweakness_update update
  def update
    enemyweakness_update
    EnemyWeakness.poll_key rescue nil
  end
end
