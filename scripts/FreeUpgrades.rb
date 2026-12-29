#==============================================================================
# ** Free Upgrades                            BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Reinforcing weapons takes no ore, and you don't need to have any. That
#    goes for every level, and for the last step that turns a +9 weapon into
#    its final form.
#
#  GOOD TO KNOW
#    - It works wherever the game lets you reinforce: with the Polar Bear in
#      the Library Dream, and with Mabel.
#    - You still need the weapon itself, and it's used up as always: you get
#      the next level for it.
#    - The Broken Sword's Rubbish isn't needed either.
#    - Ore you own isn't touched.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module FreeUpgrades
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED = true  # false = reinforcing uses ore as normal

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # A recipe: [souls, [kind, id, how many], ...], kind "I", "W" or "A" for
  # item, weapon and armor. Without its items, if a weapon goes into it.
  def self.free(recipe)
    return recipe unless recipe[1..-1].any? { |kind, _, _| kind == "W" }
    recipe.reject { |part| part.is_a?(Array) && part[0] == "I" }
  end
end

#==============================================================================
# ** The list of what you can make (script "アイテム合成"). The game's own
#    recipes stay as they are.
#==============================================================================
class Window_ItemSynthesisList < Window_Selectable
  alias freeupgrades_make_item_list make_item_list
  def make_item_list
    @freeupgrades_own ||= @shop_recipes
    @shop_recipes = FreeUpgrades.opt(:ENABLED) ? @freeupgrades_own.map { |r| FreeUpgrades.free(r) } : @freeupgrades_own
    freeupgrades_make_item_list
  end
end
