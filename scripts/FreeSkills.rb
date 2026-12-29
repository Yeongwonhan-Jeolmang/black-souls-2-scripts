#==============================================================================
# ** Free Skills                            BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Your skills and spells cost nothing, in battle and in the menu: no MP,
#    and no HP for the few that take some of yours. You can also use them
#    with too little MP. Works for your companions too, not for enemies.
#
#  GOOD TO KNOW
#    - Everything else about a skill stays: what you need to have equipped,
#      Silence, and the turns it cools down (see the No Cooldowns mod).
#    - Enemies can still drain your MP.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module FreeSkills
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED = true   # false = skills cost MP and HP as normal

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end
end

class Game_Actor < Game_Battler
  # The costs, also what the skill lists show.
  [:skill_mp_cost, :skill_tp_cost, :skill_hp_cost, :skill_gold_cost].each do |cost|
    next unless method_defined?(cost)
    normal = :"freeskills_#{cost}"
    alias_method normal, cost
    define_method(cost) { |skill| FreeSkills.opt(:ENABLED) ? 0 : send(normal, skill) }
  end

  alias freeskills_skill_cost_payable? skill_cost_payable?
  def skill_cost_payable?(skill)
    FreeSkills.opt(:ENABLED) || freeskills_skill_cost_payable?(skill)
  end

  alias freeskills_pay_skill_cost pay_skill_cost
  def pay_skill_cost(skill)
    freeskills_pay_skill_cost(skill) unless FreeSkills.opt(:ENABLED)
  end
end
