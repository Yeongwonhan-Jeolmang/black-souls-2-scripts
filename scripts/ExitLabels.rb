#==============================================================================
# ** Exit Labels                              BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    When you get close to a door, path or map edge, a small label shows
#    where it leads: "To Lutwidge Town". If it stays in the same zone it says
#    "Another part of Spore Forest".
#
#  GOOD TO KNOW
#    It names the place even if you've never been there.
#
#    It reads where the exit goes at that moment, so an exit that leads
#    somewhere else later in the story gets the right name then. Doors that
#    are still locked have no label until they open.
#
#    Warps you choose from a menu, and places without a name in the game,
#    have no label. Labels hide during conversations and cutscenes.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module ExitLabels
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  ENABLED   = true   # show the labels
  SAME_ZONE = true   # also label exits that stay in the same zone
  RANGE     = 5      # how close you have to be, in steps

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # The game's own name for each place, and the maps that use it. ("Nameless
  # Forest" is only in the developers' own list.)
  PLACES = {
    "Crash Chamber" => [1],
    "Lutwidge Town" => [2, 5],
    "Brothel Street" => [3, 4],
    "Park of Fog" => [6],
    "Upper Lutwidge Town" => [8, 153],
    "Ox Ward University" => [9, 155],
    "Elevator" => [10, 23, 55, 129, 330],
    "Ship Graveyard" => [11, 13],
    "Mental Ward" => [12, 50, 66, 67, 68, 69, 176],
    "HMS Erebus" => [14, 15],
    "Torture Chambers" => [16, 63],
    "The Surface of the Moon" => [17],
    "Ruined House" => [18],
    "Basement" => [19, 81, 261],
    "Witch's House" => [20, 21],
    "Twins' Room" => [22],
    "Sick Clock Tower" => [24, 157, 158, 159, 160],
    "Billingsgate Fish Market" => [25, 86, 91],
    "Beach of Grief" => [26, 113, 201],
    "Sea Turtle Restaurant" => [27],
    "Oysters' Rotted Sea" => [28, 117, 118, 120, 122, 123, 124, 140],
    "Slaughterhouse" => [30, 95, 96, 102, 103, 105, 106],
    "Carroll River" => [31, 107, 108, 146],
    "Old Sheep's Shop" => [32, 111],
    "Liddell Cemetery" => [33],
    "Ripon Grand Cathedral" => [34],
    "Garden of the Heart" => [35, 104],
    "Red Castle Frissel" => [36, 135, 143, 145, 148],
    "Pond of Bloody Tears" => [37, 64, 65],
    "Spore Forest" => [38, 71, 72, 73, 87, 88, 89, 90],
    "Mushroom Village" => [39],
    "Backyard" => [40],
    "Duchess' Mansion" => [41, 75, 76, 77, 78, 79, 200],
    "Stomach" => [42],
    "Jubjub's Nest" => [43],
    "Nameless Forest" => [44, 161, 162],
    "Abandoned Station Hanover" => [45],
    "Queensland" => [46, 57, 177, 260, 275],
    "Fuming Forest" => [47, 126, 127, 128, 182, 311],
    "Stairs to the Attic" => [48],
    "Little Girl's Nightmare" => [49, 178, 194, 273],
    "Rabbit Hole" => [51, 53],
    "Beheading Information Desk" => [52],
    "Hall" => [54, 150],
    "Sewer" => [56],
    "Dodgson Bridge" => [58],
    "Prostitute's Hut" => [59],
    "Fairy Jail" => [60],
    "Crypt" => [61],
    "Serpent God's Altar" => [62],
    "Witch's House Ruins" => [70],
    "Caterpillar's Spot" => [74],
    "Dinner Party" => [80],
    "Gullet" => [82],
    "Foodproductive Organs" => [83],
    "Intestines" => [84],
    "Isolation Room" => [85],
    "Freezer" => [92],
    "Billingsgate Wharf" => [93],
    "Storage" => [94],
    "Room of Reminiscence" => [100],
    "Library Dream" => [101],
    "Riverside" => [109, 180, 193],
    "The Terrible Tragic Hotel" => [112],
    "Passenger Ship Atlantica" => [114],
    "Pumpkin Base" => [115, 116],
    "Temple of Depths" => [119],
    "Walrus' Dwelling" => [125],
    "Tenniel Bridge" => [130],
    "Underbridge" => [131],
    "Rabbit Kingdom" => [132],
    "Bandersnatch's Dwelling" => [133],
    "Croquet Grounds" => [134],
    "Giant Hall" => [136],
    "Queen's Chamber" => [137],
    "Treasury" => [138],
    "Deep Sea" => [139, 141],
    "Atrium" => [142],
    "The Court" => [144],
    "Execution Site" => [147],
    "Dean's Room" => [149],
    "Ruined Brothel" => [151],
    "Dungeon" => [152, 198, 215],
    "Library" => [154],
    "Endless Tea Party" => [156],
    "Queensland-Bound" => [163],
    "Cliff of Night-gaunts" => [164],
    "Queen's Castle" => [165, 168, 170],
    "Charles Tavern" => [166],
    "Theater" => [167],
    "Red Room" => [169],
    "The World's Dream" => [171],
    "Child's Room" => [172],
    "Stuffed Toy Dump" => [173],
    "Circus Tent" => [174],
    "Love" => [179],
    "Fairy Tale Archive" => [181],
    "Well" => [184],
    "House for the Princess" => [196, 197],
    "Chaos Dungeon" => [202],
    "Corpse-Eating Demon's Den" => [252],
    "Lovecraft Cinema" => [274],
    "Mystery Maze" => [276],
    "Hidden Snow Garden" => [304],
    "Crimean Nursing Graveyard" => [310, 312, 313, 314, 316, 318, 319, 320, 321, 322, 323, 324, 328, 329, 358],
    "Coffin" => [317],
    "Battlefield" => [326],
    "Graveyard" => [327],
    "Deserted Snowy Road" => [331],
    "White Beach" => [332],
    "Avalanche Woods" => [333],
    "Unicorn's Forest" => [334],
    "Lion's Fort" => [335],
    "Snowfield" => [336, 337],
    "Mountains of Madness" => [338, 340],
    "White Gate" => [339],
    "Igloo" => [341],
    "Suspension Bridge" => [342],
    "Windless Valley" => [343, 344],
    "White Castletown" => [345, 346, 347, 349, 352, 409, 410],
    "Remote Jail" => [348],
    "White Garden" => [350],
    "Dueling Grounds" => [351],
    "Winterbell" => [353, 354, 355, 356, 360, 375, 376, 377],
    "Temple" => [357],
    "Storeroom" => [359],
    "The Throne" => [361],
    "Underground Staircase" => [362],
    "Living Room" => [379],
    "1st Floor Corridor" => [380],
    "Vestibule" => [381],
    "2nd Floor Corridor" => [382],
    "My Room" => [383],
    "Second Daughter's Room" => [384],
    "Third Daughter's Room" => [385],
    "Eldest Daughter's Room" => [386],
  }
  NAMES = {}
  PLACES.each { |name, maps| maps.each { |m| NAMES[m] = name } }

  # Settings come from the Mod Menu when it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  # The map a transfer event leads to when you walk into it, or nil if it
  # isn't a plain exit: it asks something first, starts a fight, or can
  # lead to more than one place.
  def self.destination(list)
    return nil unless list
    return nil if list.any? { |c| c.code == 102 || c.code == 301 }
    moves = list.select { |c| c.code == 201 }
    return nil if moves.empty? || moves.any? { |c| c.parameters[0] != 0 }
    maps = moves.map { |c| c.parameters[1] }.uniq - [$game_map.map_id]
    maps.size == 1 ? maps[0] : nil
  end

  # Text for an exit from this map to that one, or nil for no label.
  def self.text(from, to)
    name = NAMES[to]
    return nil unless name
    return "To #{name}" if name != NAMES[from]
    opt(:SAME_ZONE) ? "Another part of #{name}" : nil
  end

  # Some maps have no events at their edges: stepping on a region runs a
  # common event there. Script "リージョンイベント". [[text, x, y], ...]
  def self.region_exits
    return @region_exits if @region_map == $game_map.map_id
    @region_map   = $game_map.map_id
    @region_exits = []
    texts = {}
    ($game_map.instance_variable_get(:@event_call_regions) || {}).each do |region, (event, _)|
      list = $data_common_events[event].list
      next if list.any? { |c| c.code == 117 && c.parameters[0] == 11 }   # you fall to your death
      to = destination(list)
      texts[region] = to && text($game_map.map_id, to)
    end
    return @region_exits if texts.values.compact.empty?
    $game_map.width.times do |x|
      $game_map.height.times { |y| t = texts[$game_map.region_id(x, y)]; @region_exits << [t, x, y] if t }
    end
    @region_exits
  end

  # Exits on this map, tiles side by side with the same text joined up:
  # [text, [[x, y], ...]]
  def self.exits
    tiles = {}
    $game_map.events.values.each do |ev|
      next unless ev.trigger == 1
      to = destination(ev.list)
      t  = to && text($game_map.map_id, to)
      (tiles[t] ||= []) << [ev.x, ev.y] if t
    end
    region_exits.each { |t, x, y| (tiles[t] ||= []) << [x, y] }
    groups = []
    tiles.each do |t, list|
      until list.empty?
        group = [list.shift]
        group.each do |x, y|   # grows while it runs
          near, list = list.partition { |a, b| (a - x).abs <= 1 && (b - y).abs <= 1 }
          group.concat(near)
        end
        groups << [t, group]
      end
    end
    groups
  end
end

#==============================================================================
# ** ExitLabelSprites - the labels on the map
#==============================================================================
class ExitLabelSprites
  Z       = 61
  HEIGHT  = 26
  RECHECK = 30    # frames between looks at the exits
  FADE    = 24    # opacity change per frame

  def initialize
    @sprites = {}   # group => sprite
    @groups  = []
    @frame   = 0
  end

  def update
    @frame += 1
    if @map_id != $game_map.map_id
      clear
      @map_id = $game_map.map_id
      @groups = ExitLabels.exits
    elsif @frame % RECHECK == 0
      @groups = ExitLabels.exits
    end
    show = ExitLabels.opt(:ENABLED) && !$game_map.interpreter.running? && !$game_message.busy?
    near = show ? @groups.select { |g| near_tiles(g).size > 0 } : []
    near.each { |g| @sprites[g] ||= new_label(g[0]) }
    taken = []
    @sprites.keys.each do |g|
      s = @sprites[g]
      if near.include?(g)
        place(s, g, taken)
        s.opacity = [s.opacity + FADE, 255].min
      else
        s.opacity -= FADE
        remove(g) if s.opacity <= 0 || !show
      end
    end
  end

  def near_tiles(group)
    r = ExitLabels::RANGE
    group[1].select { |x, y| ($game_player.x - x).abs <= r && ($game_player.y - y).abs <= r }
  end

  # Above the middle of the tiles near you, inside the screen, and not on
  # top of another label.
  def place(sprite, group, taken)
    tiles = near_tiles(group)
    x = tiles.inject(0.0) { |s, t| s + $game_map.adjust_x(t[0]) } / tiles.size * 32 + 16
    y = tiles.map { |t| $game_map.adjust_y(t[1]) }.min * 32 - HEIGHT - 4
    w = sprite.bitmap.width
    x = [[x.to_i - w / 2, 4].max, Graphics.width - w - 4].min
    y = [[y.to_i, 36].max, Graphics.height - HEIGHT - 4].min
    y += HEIGHT + 2 while taken.any? { |a, b, c| (b - y).abs < HEIGHT && a < x + w && x < a + c }
    y = 36 if y > Graphics.height - HEIGHT
    taken << [x, y, w]
    sprite.x, sprite.y = x, y
  end

  def new_label(text)
    s = Sprite.new
    s.bitmap = Bitmap.new(1, 1)
    s.bitmap.font.size = 20
    w = s.bitmap.text_size(text).width + 20
    s.bitmap.dispose
    b = s.bitmap = Bitmap.new(w, HEIGHT)
    b.fill_rect(0, 0, w, HEIGHT, Color.new(0, 0, 0, 160))
    b.font.size  = 20
    b.font.color = Color.new(255, 240, 200)
    b.draw_text(8, 0, w - 16, HEIGHT, text, 1)
    s.z = Z
    s.opacity = 0
    s
  end

  def remove(group)
    s = @sprites.delete(group)
    s.bitmap.dispose
    s.dispose
  end

  def clear
    @sprites.keys.each { |g| remove(g) }
  end
end

#==============================================================================
# ** Hooks
#==============================================================================
class Scene_Map < Scene_Base
  alias exitlabels_update update
  def update
    exitlabels_update
    return if scene_changing?
    @exit_labels ||= ExitLabelSprites.new
    @exit_labels.update
  end

  alias exitlabels_terminate terminate
  def terminate
    exitlabels_terminate
    @exit_labels.clear if @exit_labels
    @exit_labels = nil
  end
end
