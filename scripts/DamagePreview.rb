#==============================================================================
# ** Damage Preview                         BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    While you pick a target, shows how much your attack, skill or item will
#    do to that enemy, and whether it would kill it. Attacks that hit
#    everyone have no target to pick, so for those it's shown while they're
#    selected in the list.
#
#    The same for healing: how much HP or MP it gives, and how much of that
#    would be wasted.
#
#    While you choose what to do, a line shows the strongest attack the
#    enemies can do next, what it would do to you and how many of those you
#    can take. If you can't take it, heal, guard or dodge.
#
#  GOOD TO KNOW
#    - It uses the game's own numbers: the skill's formula, weaknesses,
#      defense, buffs and guarding. "240-360" is the lowest and highest it
#      can do. Critical hits do three times that.
#    - It goes by how things are now. Your enemies may act, guard or change
#      before you hit. If killing this form of a boss brings out the next
#      one, it says so.
#    - The enemies' strongest attack is the most it can do without a critical
#      hit. Only attacks they can choose on their next turn count, so a big
#      one shows up once they're charging it.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module DamagePreview
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED = true   # false = no preview
  AREA    = true   # also for attacks on all enemies, in the skill list
  CHANCES = true   # the chance to hit and to do a critical hit
  HEALING = true   # also for healing
  DANGER  = true   # the strongest attack the enemies can do next

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  LAST_STAND = 59  # Grit: leaves you 1 HP instead of dying

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  Numbers = Struct.new(:low, :high, :crit, :hits, :hit, :cri, :reflect, :last_stand)

  # Does this do damage to an enemy's HP?
  def self.attack?(item)
    item && item.for_opponent? && [1, 5].include?(item.damage.type)
  end

  # The chance, in %, that a guard doesn't count against this attack (script
  # "防御無視攻撃"). 100 or more: it never does.
  def self.through_guard(user, item)
    pct  = user.feature_objects.inject(0) { |r, f| r + eval(f.f_void_guard_rate) }
    pct += eval(item.is_void_guard_rate)
    pct += user.skills.inject(0) { |r, s| r + eval(s.f_void_guard_rate) } if user.actor? && V_GUARD::S_VAL
    pct
  end

  # Runs the block with the part of the target's defense rates that this
  # attack goes through left out (script "防御無視").
  def self.piercing(user, item, target)
    was = target.instance_variable_get(:@damage_rate_penetrate)
    target.instance_variable_set(:@damage_rate_penetrate, target.create_damage_rate_penetrate(user, item))
    yield
  ensure
    target.instance_variable_set(:@damage_rate_penetrate, was)
  end

  # The same steps as Game_Battler#make_damage_value, without the dice.
  def self.numbers(user, item, target)
    piercing(user, item, target) { work_out(user, item, target) }
  end

  def self.work_out(user, item, target)
    through = target.guard? ? through_guard(user, item) : 0
    base = item.damage.eval(user, target, $game_variables)
    base *= target.item_element_rate(user, item)
    base *= target.pdr if item.physical?
    base *= target.mdr if item.magical?
    base *= target.rec if item.damage.recover?
    low, high  = ends(target, item, base, through)
    _, crit    = ends(target, item, target.apply_critical(base), through)
    cri = target.item_cri(user, item)
    cri = 0.0 if high <= 0
    all = defined?(OneHitKill) && OneHitKill.applies?(user, target, item)
    low, high, cri = [target.hp, 1].max, [target.hp, 1].max, 0.0 if all
    hit = [[target.item_hit(user, item), 0.0].max, 1.0].min * (1.0 - [[target.item_eva(user, item), 0.0].max, 1.0].min)
    Numbers.new(low, high, crit, hits(user, item), hit, [cri, 1.0].min, [target.item_mrf(user, item), 1.0].min,
                target.state?(LAST_STAND) && target.hp > 1)
  end

  # The lowest and the highest. If it only sometimes gets through a guard,
  # the lowest is with the guard and the highest without.
  def self.ends(target, item, value, through = 0)
    amp = [value.abs * item.damage.variance / 100, 0].max.to_i
    low, high = value - amp, value + amp
    low  = target.apply_guard(low)  unless through >= 100
    high = target.apply_guard(high) unless through > 0
    [low.to_i, high.to_i]
  end

  # How often it hits one enemy.
  def self.hits(user, item)
    n = item.need_selection? && item == $data_skills[user.attack_skill_id] ? 1 + user.atk_times_add.to_i : 1
    n * item.repeats
  end

  def self.comma(n); n.to_i.to_s.reverse.scan(/\d{1,3}/).join(",").reverse; end

  def self.range(low, high)
    low == high ? comma(high) : "#{comma(low)}-#{comma(high)}"
  end

  def self.amount(n)
    return "No damage" if n.high == 0
    return "Heals it by #{range(-n.high, -n.low)}" if n.high < 0
    low = [n.low, 0].max
    text = "#{range(low, n.high)} damage"
    n.hits > 1 ? "#{n.hits} hits of #{range(low, n.high)}: #{range(low * n.hits, n.high * n.hits)} damage" : text
  end

  # [text, :good/:maybe/:none]
  def self.verdict(n, hp)
    return ["", :none] if n.high <= 0
    low, high = [n.low, 0].max * n.hits, n.high * n.hits
    if n.last_stand && high >= hp
      return ["Leaves it 1 HP: it's holding on", :maybe]
    elsif low >= hp
      return ["Kills it#{sure?(n) ? '' : n.hits > 1 ? ' if every hit lands' : ' if it hits'}", :good]
    elsif high >= hp
      return ["Might kill it", :maybe]
    elsif n.cri > 0 && n.crit * n.hits >= hp
      return ["Only a critical hit can kill it", :maybe]
    end
    turns = [(hp / ((low + high) / 2.0)).ceil, 2].max
    ["Won't kill it: it takes about #{turns > 99 ? 'a hundred or more' : turns} of these", :none]
  end

  #--------------------------------------------------------------------------
  # * Another form after this one? The battle's own events change the enemy
  #   and heal it once its HP is gone.
  #--------------------------------------------------------------------------
  def self.next_form?(target)
    return false unless target.enemy? && $game_troop.members[target.index].equal?(target)
    $game_troop.troop.pages.any? do |page|
      c = page.condition
      next false unless c.enemy_valid && c.enemy_index == target.index && c.enemy_hp <= 1
      changes?(page.list, target)
    end
  end

  # Would these commands change and heal it? Goes by how things are now.
  def self.changes?(list, target)
    turned = healed = false
    skip = nil      # inside the half of a condition that doesn't run
    took = {}
    list.each_with_index do |c, i|
      skip = nil if skip && c.indent <= skip
      next if skip
      p = c.parameters
      case c.code
      when 111
        took[c.indent] = true?(list, i)
        skip = c.indent unless took[c.indent]
      when 411 then skip = c.indent if took[c.indent]
      when 336 then turned ||= p[0] == target.index && p[1] != target.enemy_id
      when 334 then healed ||= [-1, target.index].include?(p[0])
      end
    end
    turned && healed
  end

  # The game itself answers, except for scripts.
  def self.true?(list, i)
    return false if list[i].parameters[0] == 12
    ask = Game_Interpreter.new
    { :@map_id => 0, :@event_id => 0, :@list => [list[i], list[-1]], :@index => 0,
      :@indent => list[i].indent, :@params => list[i].parameters }.each { |n, v| ask.instance_variable_set(n, v) }
    ask.command_111
    ask.instance_variable_get(:@branch)[list[i].indent] ? true : false
  end

  #--------------------------------------------------------------------------
  # * The strongest attack the enemies can do next
  #--------------------------------------------------------------------------
  # The skills an enemy can choose on its next turn, the way the game picks
  # them: only those rated close to the best one. Whether a skill's turn has
  # come may have changed by then, so those all count.
  def self.moves(foe)
    sure, maybe = [], []
    foe.enemy.actions.each do |a|
      skill = $data_skills[a.skill_id]
      next unless skill && foe.usable?(skill)
      if a.condition_type == 1 then maybe << a
      elsif foe.conditions_met?(a) then sure << a
      end
    end
    best = sure.map { |a| a.rating }.max || 0
    (sure + maybe).select { |a| a.rating > best - 3 }.map { |a| $data_skills[a.skill_id] }.uniq
  end

  # [enemy, skill, damage], or nil if nothing would hurt.
  def self.strongest(user)
    return nil if defined?(GodMode) && GodMode.protects?(user)
    best = nil
    $game_troop.alive_members.select { |e| e.movable? }.each do |foe|
      moves(foe).each do |skill|
        next unless attack?(skill)
        n = numbers(foe, skill, user) rescue next
        sum = n.high * n.hits
        best = [foe, skill, sum] if sum > 0 && (best.nil? || sum > best[2])
      end
    end
    best
  end

  # [what it does, how many you can take, colour]
  def self.danger(user)
    foe, skill, sum = strongest(user)
    return nil unless foe
    name = skill.name.strip.empty? || skill.id == foe.attack_skill_id ? "Attack" : skill.name.sub(/ Enemy\z/, "").squeeze(" ")
    who  = $game_troop.alive_members.size > 1 ? " (#{foe.name})" : ""
    take = (user.hp / sum.to_f).ceil
    text = take <= 1 ? "It would kill you" : take > 20 ? "It hardly hurts you" : "#{take} of these kill you"
    ["Strongest next: #{name}#{who}, up to #{comma(sum)} of your #{comma(user.hp)} HP", text, take <= 1 ? :bad : take == 2 ? :maybe : take > 5 ? :good : :none]
  end

  def self.sure?(n); n.hit >= 0.995 && n.reflect < 0.005; end

  def self.chances(n)
    return "" if !opt(:CHANCES) || n.high <= 0
    list = []
    list << "Hits #{(n.hit * 100).round}%"
    list << "Critical #{(n.cri * 100).round}%" if n.cri >= 0.005
    list << "Reflected #{(n.reflect * 100).round}%" if n.reflect >= 0.005
    list.join("   ")
  end

  # Lines for one target: [damage, chances, what comes of it, its colour]
  def self.one(user, item, target)
    n = numbers(user, item, target)
    text, kind = verdict(n, target.hp)
    text = text.sub("Kills it", "Ends this form").sub("Might kill it", "Might end this form").sub("kill it", "end this form") + ". The next one follows" if kind != :none && !n.last_stand && next_form?(target)
    [amount(n), chances(n), text, kind]
  end

  #--------------------------------------------------------------------------
  # * Healing: [lowest HP, highest HP, MP], brings back?
  #--------------------------------------------------------------------------
  HP, MP, STATE, REMOVE = 11, 12, 21, 22      # item effects
  DEATH = 1

  def self.heals?(item)
    item && item.for_friend? && (item.damage.recover? || item.effects.any? { |e| [HP, MP].include?(e.code) && (e.value1 > 0 || e.value2 > 0) })
  end

  # The same steps as Game_Battler#item_apply.
  def self.healing(user, item, target)
    low = high = mp = 0
    if item.damage.recover?
      n = numbers(user, item, target)
      a = [n.low, n.high].map { |v| -v }.sort
      if item.damage.to_mp? then mp += a[0]
      elsif blocked(target, 0) < 100 then low, high = a
      end
    end
    pha = item.is_a?(RPG::Item) ? user.pha : 1
    # Once the first part of it was stopped, the rest of it is too, even if it
    # takes away what stopped it.
    first  = item.damage.recover? && (item.damage.to_mp? ? 1 : 0)
    halted = first && blocked(target, first) >= 100 ? first : nil
    cured  = []
    more = 1.0     # a status it puts on first may raise max HP, and so what it heals
    item.effects.each do |e|
      case e.code
      when STATE
        if e.value1 >= 1.0 && e.data_id > 0 && !target.state?(e.data_id) && target.state_addable?(e.data_id)
          $data_states[e.data_id].features.each { |f| more *= f.value if f.code == 21 && f.data_id == 0 }
        end
      when HP
        v = halted == 0 || blocked(target, 0, cured) >= 100 ? 0 : (((target.mhp * more).to_i * e.value1 + e.value2) * target.rec * pha).to_i
        low  += v
        high += v
      when MP
        mp += halted == 1 || blocked(target, 1, cured) >= 100 ? 0 : ((target.mmp * e.value1 + e.value2) * target.rec * pha).to_i
      when REMOVE
        cured << $data_states[e.data_id] if e.value1 >= 1.0
        (low += 1; high += 1) if e.data_id == DEATH && target.dead? && high == 0
      end
    end
    [low * item.repeats, high * item.repeats, mp * item.repeats]
  end

  # The chance in percent that a status stops it (0 = HP, 1 = MP).
  # cured: statuses that the same item takes away first.
  def self.blocked(target, kind, cured = [])
    return 0 unless RPG::BaseItem.method_defined?(:hm_rv_array)
    target.feature_objects.inject(0) { |sum, f| cured.include?(f) ? sum : sum + f.hm_rv_array[kind] }
  end

  # Some statuses turn healing into damage.
  def self.reversed?(target); blocked(target, 2) >= 100; end

  def self.heal_one(user, item, target)
    if item.for_dead_friend? != target.dead?
      return ["No effect", "", target.dead? ? "#{target.name} is down" : "#{target.name} isn't down", :none]
    end
    if reversed?(target)
      return ["Damage instead of healing", "", "A status turns healing against #{target.name}", :none]
    end
    low, high, mp = healing(user, item, target)
    stop = high == 0 && blocked(target, 0) >= 100 && (item.damage.recover? || item.effects.any? { |e| e.code == HP })
    return ["No effect", "", "A status stops #{target.name} from getting HP back", :none] if stop && mp == 0
    gets = []
    gets << "#{range(low, high)} HP" if high > 0
    gets << "#{comma(mp)} MP"        if mp > 0
    text = "#{target.dead? ? 'Brings back with' : 'Heals'} #{gets.empty? ? 'nothing' : gets.join(' and ')}"
    [text, ""] + waste(target, low, high, mp)
  end

  # What's more than there's room for.
  def self.waste(target, low, high, mp)
    need, thirst = target.mhp - target.hp, target.mmp - target.mp
    lost = []
    a, b = [low - need, 0].max, [high - need, 0].max
    lost << (a == b ? "#{comma(b)} HP" : a == 0 ? "up to #{comma(b)} HP" : "#{range(a, b)} HP") if b > 0
    lost << "#{comma(mp - thirst)} MP" if mp > thirst
    return ["#{lost.join(' and ')} wasted", (high <= 0 || low - a <= 0) && (mp <= 0 || thirst <= 0) ? :none : :maybe] unless lost.empty?
    left = need - high
    return ["Nothing wasted", :good] if high <= 0 || left <= 0
    ["Nothing wasted, still #{need - low == left ? '' : 'about '}#{comma(need - (low + high) / 2)} HP short", :good]
  end

  # For healing without a target to pick: yourself or everyone.
  def self.heal_all(user, item)
    list = item.for_user? ? [user] : $game_party.members.select { |m| m.dead? == item.for_dead_friend? }
    return ["No effect", "", "Nobody is down", :none] if list.empty?
    return heal_one(user, item, list[0]) if item.for_user?
    bad = list.select { |m| reversed?(m) }.map { |m| m.name }
    return ["Damage instead of healing", "", "A status turns healing against #{bad.size == list.size ? 'everyone' : bad.join(' and ')}", :none] unless bad.empty?
    all  = list.map { |m| healing(user, item, m) }
    low, high, mp = all.map { |a| a[0] }.min, all.map { |a| a[1] }.max, all.map { |a| a[2] }.max
    gets = []
    gets << "#{range(low, high)} HP" if high > 0
    gets << "#{comma(mp)} MP"        if mp > 0
    full = list.zip(all).select { |m, a| m.mhp - m.hp < a[0] || a[0] == 0 }.map { |m, _| m.name }
    text = full.empty? ? "Nothing wasted" : full.size == list.size ? "Some of it wasted on everyone" : "Some of it wasted on #{full.join(', ')}"
    ["#{item.for_dead_friend? ? 'Brings everyone back with' : 'Heals everyone by'} #{gets.join(' and ')}", "", text, full.empty? ? :good : :maybe]
  end

  # For an attack without a target to pick.
  def self.everyone(user, item, foes)
    all  = foes.map { |f| [f, numbers(user, item, f)] }
    low  = all.map { |_, n| [n.low, 0].max }.min
    high = all.map { |_, n| n.high }.max
    return ["No damage", "", "", :none] if high <= 0
    each = all[0][1].hits
    if item.for_random?
      head = "#{item.number_of_targets * item.repeats} hits on random enemies: #{range(low, high)} each"
      return [head, "", "", :none]
    end
    head  = "All enemies: #{each > 1 ? "#{each} hits of " : ''}#{range(low, high)} damage"
    kinds = all.map { |f, n| [f, verdict(n, f.hp)[1]] }
    dead  = kinds.select { |_, k| k == :good }.map { |f, _| f.name }
    maybe = kinds.select { |_, k| k == :maybe }.map { |f, _| f.name }
    text  = [["Kills", dead], ["Might kill", maybe]].reject { |_, l| l.empty? }.map { |t, l|
      "#{t} #{l.size == foes.size && foes.size > 1 ? 'all of them' : l.size > 2 ? "#{l.size} of #{foes.size}" : l.join(' and ')}"
    }.join(". ")
    hit = all.map { |_, n| n.hit }.min
    [head, opt(:CHANCES) ? "Hits #{(hit * 100).round}%" : "", text.empty? ? "Kills none of them" : text, dead.any? ? :good : maybe.any? ? :maybe : :none]
  end
end

#==============================================================================
# ** The box
#==============================================================================
class Window_DamagePreview < Window_Base
  LINE   = 20
  COLORS = { :good => Color.new(130, 230, 130), :maybe => Color.new(255, 215, 120), :none => Color.new(225, 225, 225) }

  def initialize
    super(128, 0, Graphics.width - 128, LINE * 2 + standard_padding * 2)
    self.z = 151
    self.back_opacity = 230
    self.visible = false
  end

  def standard_padding; 8; end

  def show_lines(lines, y)
    self.y = y
    self.visible = true
    return if lines == @shown
    @shown = lines
    contents.clear
    contents.font.size = 18
    side = lines[1].empty? ? 0 : text_size(lines[1]).width + 8
    change_color(normal_color)
    draw_fitting(4, 0, contents.width - 8 - side, lines[0])
    change_color(system_color)
    draw_text(contents.width - 4 - side, 0, side, LINE, lines[1], 2)
    change_color(COLORS[lines[3]])
    draw_fitting(4, LINE, contents.width - 8, lines[2])
  end

  # Smaller letters when it doesn't fit, instead of squeezed ones.
  def draw_fitting(x, y, width, text)
    contents.font.size -= 1 while contents.font.size > 12 && text_size(text).width > width
    draw_text(x, y, width, LINE, text)
    contents.font.size = 18
  end
end

# The line with the strongest attack of the enemies.
class Window_DamageDanger < Window_Base
  COLORS = { :bad => Color.new(255, 130, 110), :maybe => Color.new(255, 215, 120), :good => Color.new(130, 230, 130), :none => Color.new(225, 225, 225) }

  def initialize
    super(0, 0, Graphics.width, 20 + standard_padding * 2)
    self.z = 149
    self.back_opacity = 220
    self.visible = false
  end

  def standard_padding; 8; end

  def show_danger(danger, y)
    self.y = y
    self.visible = true
    return if danger == @shown
    @shown = danger
    contents.clear
    contents.font.size = 18
    side = text_size(danger[1]).width + 8
    change_color(COLORS[danger[2]])
    draw_text(contents.width - 4 - side, 0, side, 20, danger[1], 2)
    change_color(normal_color)
    room = contents.width - 16 - side
    contents.font.size -= 1 while contents.font.size > 12 && text_size(danger[0]).width > room
    draw_text(4, 0, room, 20, danger[0])
  end
end

class Scene_Battle < Scene_Base
  alias damagepreview_create_all_windows create_all_windows
  def create_all_windows
    damagepreview_create_all_windows
    @damagepreview_window = Window_DamagePreview.new
    @damagedanger_window  = Window_DamageDanger.new
  end

  alias damagepreview_update_basic update_basic
  def update_basic
    damagepreview_update_basic
    damagepreview_refresh
    damagepreview_danger
  end

  # While you choose what to do, below what else is at the top.
  def damagepreview_danger
    w = @damagedanger_window
    return if w.nil? || w.disposed?
    user = BattleManager.actor
    choosing = user && [@party_command_window, @actor_command_window].any? { |c| c && c.active && c.open? }
    looking  = @enemyweakness_window && !@enemyweakness_window.disposed? && @enemyweakness_window.visible
    unless choosing && !looking && DamagePreview.opt(:ENABLED) && DamagePreview.opt(:DANGER)
      @damagepreview_threat_now = nil
      return w.visible = false
    end
    now = ([user] + $game_troop.alive_members).map { |b| [b.object_id, b.hp, b.mp, b.states.map { |s| s.id }, b.instance_variable_get(:@buffs).to_a.dup] }
    now << $game_troop.turn_count << (defined?(GodMode) && GodMode.protects?(user))
    unless now == @damagepreview_threat_now
      @damagepreview_threat_now = now
      @damagepreview_threat     = DamagePreview.danger(user)
    end
    return w.visible = false unless @damagepreview_threat
    y = [@turnorder_window, @breakalert_window].map { |o| o && !o.disposed? && o.visible ? o.y + o.height : 0 }.max
    w.show_danger(@damagepreview_threat, y)
  end

  def damagepreview_refresh
    w = @damagepreview_window
    return if w.nil? || w.disposed?
    lines, y = DamagePreview.opt(:ENABLED) ? damagepreview_lines : nil
    lines ? w.show_lines(lines, y) : w.visible = false
  end

  # [lines, y], or nil. Only worked out again when something changed.
  def damagepreview_lines
    user = BattleManager.actor
    return nil unless user
    if @enemy_window.active
      item = user.input && user.input.item
      foe  = @enemy_window.enemy
      return nil unless foe && DamagePreview.attack?(item)
      return [damagepreview_cache(user, item, [foe]) { DamagePreview.one(user, item, foe) }, damagepreview_top]
    end
    if @actor_window.active
      item = user.input && user.input.item
      pal  = $game_party.members[@actor_window.index]
      return nil unless pal && DamagePreview.opt(:HEALING) && DamagePreview.heals?(item)
      return [damagepreview_cache(user, item, [pal]) { DamagePreview.heal_one(user, item, pal) }, @actor_window.y - @damagepreview_window.height]
    end
    list = [@skill_window, @item_window].find { |l| l && l.active && l.visible }
    item = list && list.item
    return nil if item.nil? || item.need_selection?
    heal = DamagePreview.heals?(item) && DamagePreview.opt(:HEALING)
    return nil unless heal || (DamagePreview.attack?(item) && DamagePreview.opt(:AREA))
    foes = heal ? $game_party.members : $game_troop.alive_members
    return nil if foes.empty?
    # At the end of the list the cursor isn't in.
    low  = list.cursor_rect.y > (list.height - list.standard_padding * 2) / 2
    [damagepreview_cache(user, item, foes) { heal ? DamagePreview.heal_all(user, item) : DamagePreview.everyone(user, item, foes) },
     low ? list.y : list.y + list.height - @damagepreview_window.height]
  end

  # Below what else is at the top. At the bottom it would cover the enemies'
  # HP bars.
  def damagepreview_top
    [@help_window, @enemyweakness_window, @turnorder_window].map { |w| w && !w.disposed? && w.visible ? w.y + w.height : 0 }.max
  end

  def damagepreview_cache(user, item, foes)
    now = [user, item, DamagePreview.opt(:CHANCES)] + ([user] + foes).map { |b| [b.object_id, b.hp, b.mp, b.tp, b.states.map { |s| s.id }, b.instance_variable_get(:@buffs).to_a.dup] }
    now << (defined?(OneHitKill) && OneHitKill.enabled?)
    return @damagepreview_last if now == @damagepreview_now
    @damagepreview_now  = now
    @damagepreview_last = yield
  end
end
