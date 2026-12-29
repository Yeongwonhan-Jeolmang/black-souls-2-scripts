#==============================================================================
# ** Boss Tracker                             BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press Shift+F8 on the map for a checklist of every boss: which ones
#    you've beaten, where to find the others, their HP, what they're weak
#    to, what they resist and what they always drop.
#
#    There are six pages:
#      Story      the bosses that move the story forward
#      Optional   everyone else in Wonderland
#      Spirits    the Nightmare Spirits that invade you while your SEN is low
#      People     characters you only fight if you attack or lose them
#      Winter     bosses of the graveyard and Winterbell
#      Endings    bosses behind the attic door and on the hidden route
#
#  GOOD TO KNOW
#    HP and weaknesses are read from the game, so HP already includes your
#    difficulty stage.
#
#    The bosses of the Chaos Dungeon and Ashes Reignited aren't listed:
#    they come back on every run.
#
#    Jumping to New Game Plus clears the game's records, so the list starts
#    over with it.
#
#    It reads the game's own records, so bosses you beat before installing
#    it are already ticked. It never changes anything.
#
#  SPOILERS
#    It names every boss, including ones you haven't met.
#
#  CONTROLS
#    Left/Right page    Up/Down pick a boss    Shift hide/show beaten
#    Esc close
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module BossTracker
  #============================================================================
  # SETTINGS
  #============================================================================

  OPEN_KEY  = 0x77   # used with Shift (Windows key code); 0x77 = F8 (plain F8 is One-Hit Kill)

  DONE_MARK = "●"    # beaten
  TODO_MARK = "○"    # not beaten yet

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # name, where, records, enemies you start against, enemies it turns into
  # with full HP again, its other forms (HP carries on)
  #   records  [:sw, switch] or [:var, variable, at least]: any one of them
  #            means beaten
  #   enemies  [id, id, ...] or [[id, "short name"], ...]
  Boss = Struct.new(:name, :where, :records, :enemies, :refills, :forms)

  def self.b(name, where, records, enemies, refills = [], forms = [])
    Boss.new(name, where, records, enemies, refills, forms)
  end

  PAGES = [
    ["Story", :story], ["Optional", :optional], ["Spirits", :spirits],
    ["People", :people], ["Winter", :winter], ["Endings", :final],
  ]

  # What the Route Finder mod can lead you to for a boss: the boss itself, or
  # the zone it's in. nil without the mod, or when it isn't on its map.
  def self.route_target(boss)
    return nil unless boss && defined?(RouteFinder)
    i = RouteFinder::BOSSES.index { |b| b[0] == boss.name }
    return [:b, i] if i
    zone = RouteFinder::ZONES.map { |n, _| n }.select { |n| boss.where.include?(n) }.min_by { |n| [boss.where.index(n), -n.size] }
    zone && [:zone, zone]
  end

  BOSSES = {
    :story => [
      b("Headhunting Beast", "Beheading Information Desk, Rabbit Hole", [[:sw, 56]], [185], [184]),
      b("Beast of Distraction", "Dodgson Bridge, Lutwidge Town", [[:sw, 59]], [[186, "Beast"], [11, "Dogs"]]),
      b("Queen of Torture Tools", "Pond of Bloody Tears, past the Torture Chambers", [[:sw, 471]], [252], [254], [253]),
      b("Great Grey Eagle Edith", "Isolation Room, Mental Ward", [[:sw, 85]], [195], [], [196]),
      b("Old Knight William", "Spore Forest, the last area", [[:sw, 201]], [206]),
      b("Bellcaller Bellman", "Billingsgate Wharf, past the Fish Market", [[:sw, 78]], [[190, "Bellman"], [191, "Bonnet Maker"], [192, "Marker"], [193, "Butcher"]]),
      b("Beastclad Butcher", "Slaughterhouse, the last area", [[:sw, 83]], [194]),
      b("Beast of Conceit", "Carroll River", [[:sw, 89]], [197]),
      b("Knights of the Cards", "Queen's Chamber, Red Castle Frissel", [[:sw, 243]], [[203, "Spades"], [202, "Hearts"], [204, "Clubs"]]),
      b("Jack the Ripper", "Upper Lutwidge Town, past the Ruined Brothel", [[:sw, 90]], [198], [], [199]),
      b("Dean", "Dean's Room, Ox Ward University", [[:sw, 91]], [201]),
      b("Beast of the Bright Star", "Sick Clock Tower", [[:sw, 100]], [205]),
      b("Mad Bird Jubjub", "Jubjub's Nest, on top of the Sick Clock Tower", [[:sw, 459]], [247]),
      b("Giant House", "Backyard, past the Mushroom Village", [[:sw, 211]], [207]),
      b("Pregnant Cake", "Foodproductive Organs, inside the Infinite Food", [[:sw, 76]], [[188, "Cake"], [189, "Babies"]]),
      b("Frumious Bandersnatch", "Fuming Forest", [[:sw, 453]], [245]),
      b("Emperor and Empress", "Queen's Castle, Queensland", [[:sw, 438]], [[240, "Sibimet"], [242, "Tabikat"]]),
      b("The Deep Sea Knight", "Deep Sea, below the Ship Graveyard", [[:sw, 553]], [298], [299]),
    ],
    :optional => [
      b("Kidnapper", "Lutwidge Town or the Slaughterhouse", [[:sw, 81]], [77]),
      b("The Seven Little Goats", "Well, Liddell Cemetery", [[:sw, 98]], [148]),
      b("Bluebeard", "Torture Chambers", [[:sw, 490]], [261]),
      b("Farthest Beast Rascal", "Fairy Tale Archive, Library Dream", [[:sw, 491]], [218]),
      b("Monkey-Killing Crab", "Fish Market, after chasing off the Sly Monkey", [[:sw, 493]], [221]),
      b("Greedy Dog", "Carroll River", [[:sw, 495]], [264]),
      b("Grape Guardbeast", "Garden of the Heart, in Griffy's story", [[:var, 88, 3]], [223], [224], [225]),
      b("Boojum", "Storage, Billingsgate Wharf", [[:sw, 230]], [76]),
      b("Boy Who Cried Wolf", "Ruined Brothel", [[:sw, 494]], [262]),
      b("Vagina Dentata", "Library, Ox Ward University", [[:sw, 391]], [200]),
      b("Aberration of the Temple", "Temple of Depths, Oysters' Rotted Sea", [[:sw, 87]], [122]),
      b("Beast of Criminality", "Execution Site, Red Castle Frissel", [[:sw, 95]], [145]),
      b("Tanuki", "Fuming Forest", [[:sw, 497]], [263]),
      b("Smelter Beast", "Fuming Forest, the hidden smithy", [[:sw, 865]], [459], [], [460]),
      b("The nameless one", "Nameless Forest", [[:sw, 496]], [267]),
      b("Killer Clown Gacy", "Queensland, once you've led the clown there", [[:sw, 49]], [232]),
      b("BROWN BEAR", "Stuffed Toy Dump, Queensland, at 0 SEN", [[:sw, 441]], [231]),
      b("Winnie-the-Pooh", "Stuffed Toy Dump, Queensland", [[:sw, 498]], [266]),
      b("Infinite Food", "Basement, once the Duchess is dead or locked up", [[:sw, 223]], [208]),
      b("God's Odd Fish", "Ship Graveyard", [[:sw, 551]], [300]),
      b("Whale Beast", "Deep Sea", [[:sw, 552]], [301]),
      b("Meryphillia", "Corpse-Eating Demon's Den, Beach of Grief", [[:sw, 627]], [340]),
      b("Red Beast", "Lutwidge Town, early in the story", [[:sw, 181]], [183]),
      b("Beggar Wolf", "Lutwidge Town at 0 SEN, after Red Hood's 10 talks", [[:sw, 1098]], [594]),
    ],
    :spirits => [
      b("Ketch the Executioner", "Rabbit Hole", [[:sw, 683]], [4]),
      b("Frederick of Fear", "Lutwidge Town", [[:sw, 685]], [10]),
      b("Angel Maker Amelia", "Brothel Street", [[:sw, 687]], [[88, "Amelia"], [89, "Angel"]]),
      b("Repulsive Hindley", "Slaughterhouse", [[:sw, 681]], [[337, "Hindley"], [338, "Brady"]]),
      b("Cotton the Witch", "Ripon Grand Cathedral", [[:sw, 689]], [35]),
      b("Brownrigg", "Torture Chambers", [[:sw, 691]], [90]),
      b("Butler Archibald", "Duchess' Mansion", [[:sw, 693]], [91]),
      b("Christie", "Freezer, Billingsgate Fish Market", [[:sw, 695]], [96]),
      b("Sawney Bean", "Beach of Grief", [[:sw, 697]], [97]),
      b("Hare and Burke", "Slaughterhouse", [[:sw, 699]], [[98, "Hare"], [99, "Burke"]]),
      b("Fleeing Knight Jim", "Slaughterhouse", [[:sw, 701]], [100]),
      b("Wainwright", "Carroll River", [[:sw, 703]], [109]),
      b("Dark Doctor Harold", "Mental Ward", [[:sw, 705]], [117]),
      b("Barber Todd", "Upper Lutwidge Town", [[:sw, 707]], [130]),
      b("Franklin Bollvolt I", "Red Castle Frissel", [[:sw, 709]], [146]),
      b("Fist Duelist Byron", "Red Castle Frissel", [[:sw, 711]], [147]),
      b("Poisoner Graham", "Stomach, inside the Infinite Food", [[:sw, 713]], [[150, "Graham"], [151, "Body"]]),
      b("Acid Practitioner Haigh", "Slaughterhouse", [[:sw, 715]], [149]),
      b("Captain Kidd", "Oysters' Rotted Sea", [[:sw, 717]], [[306, "Pirate"], [303, "Kidd"], [307, "Pirate"]]),
      b("Blackbeard Edward", "Deep Sea", [[:sw, 719]], [[305, "Edward"], [308, "Ship"]]),
    ],
    :people => [
      b("Gate Soldiers", "Garden of the Heart", [[:sw, 240]], [[210, "Knapp"], [209, "Oreon"]]),
      b("Knight Pumpkin-O'", "Liddell Cemetery and Spore Forest", [[:sw, 222]], [57]),
      b("Chikerost", "Slaughterhouse, wanders", [[:sw, 622]], [330]),
      b("Doctor Blackwell", "Lutwidge Town, later the Crypt", [[:sw, 193], [:sw, 175]], [162]),
      b("Lizard Bill", "Serpent God's Altar, Ripon Grand Cathedral", [[:sw, 187]], [163]),
      b("Foolish Bird Dodo", "Pond of Bloody Tears", [[:sw, 194]], [164]),
      b("Caterpillar Shisha", "Caterpillar's Spot, Spore Forest", [[:sw, 204]], [165], [166]),
      b("The Duchess", "Dinner Party, Duchess' Mansion", [[:sw, 215]], [[167, "Duchess"], [168, "Cake"]]),
      b("Tweedledum and Dee", "Twins' Room, Mental Ward", [[:sw, 227]], [[169, "Dum"], [170, "Dee"]]),
      b("Humpty Dumpty", "Carroll River, at 0 SEN", [[:sw, 231]], [171]),
      b("Queen Lorina", "Queen's Chamber, Red Castle Frissel", [[:sw, 381]], [172]),
      b("Haigha the March Rabbit", "Endless Tea Party", [[:sw, 400]], [175]),
      b("The Dormouse", "Endless Tea Party", [[:sw, 401]], [176]),
      b("Griffin Knight Griffy", "Tenniel Bridge; the griffin if he's lost", [[:sw, 411]], [[211, "Knight"], [177, "Griffin"]]),
      b("Mock Turtle", "Sea Turtle Restaurant, only if he's lost", [[:sw, 417]], [178]),
      b("Demonbeast Victoria", "Abandoned Station Hanover", [[:sw, 430]], [213]),
      b("Black Conductor Hein", "Abandoned Station Hanover", [[:sw, 427]], [212]),
      b("Rabbit Knight Vernai", "Rabbit Hole, later the Fish Market", [[:sw, 467]], [217]),
      b("Bandersnatch", "Bandersnatch's Dwelling, Fuming Forest", [[:sw, 454]], [246]),
      b("Wicked Dragon Jabberwock", "Riverside, Carroll River", [[:sw, 463]], [249]),
      b("Red Idol Prickett", "Red Room, Queensland", [[:sw, 449], [:sw, 450]], [179], [], [180]),
      b("Wolris", "Walrus' Dwelling, Oysters' Rotted Sea", [[:sw, 549]], [319], [], [320]),
      b("Zoa", "Oysters' Rotted Sea", [[:sw, 561]], [322], [], [323]),
      b("Secret Princess Kuti", "House for the Princess, Deep Sea", [[:sw, 554]], [292]),
    ],
    :winter => [
      b("Dr. Jekyll", "Graveyard; Mad Devil Hyde can invade instead", [[:sw, 878]], [[513, "Jekyll"], [514, "Hyde"]]),
      b("Nurse Call", "Graveyard, before Florence", [[:sw, 887]], [[511, "Nurse Call"], [502, "Volunteers"]]),
      b("Founding Doctor Florence", "Graveyard, the last area", [[:sw, 888]], [492], [495]),
      b("Lingeriena", "Graveyard, if you finished her story first", [[:sw, 897]], [535], [536]),
      b("Dissolution Queen Sho", "Mountains of Madness, if you attack her", [[:sw, 910]], [518], [519]),
      b("Wind of Winterbell", "Windless Valley", [[:sw, 905]], [499], [], [500]),
      b("Prince of Hell (1st)", "Invades you in Windless Valley", [[:sw, 927]], [552]),
      b("Prince of Hell (2nd)", "White Castletown, the gate", [[:sw, 929]], [553]),
      b("Prince of Hell (3rd)", "Invades you past The Throne, or talk to him in jail", [[:sw, 933], [:sw, 924]], [554]),
      b("Black Knight Lindamea", "White Garden, White Castletown", [[:sw, 922]], [545], [550], [547]),
      b("Snow Queen Gerda", "Temple, White Castletown, once her story went wrong", [[:sw, 913]], [543]),
      b("Ghost-Finder Carnacki", "Avalanche Woods, if you attack him", [[:sw, 906]], [521]),
      b("White Unicorn Unis", "Unicorn's Forest, or the duel on Leiden's side", [[:sw, 938], [:sw, 943]], [[556, "Unis"], [557, "Copies"]]),
      b("White Lion Leiden", "Lion's Fort, or the duel on Unis' side", [[:sw, 941], [:sw, 944]], [558]),
      b("Winter Witch and Warrior", "The Throne, Winterbell", [[:sw, 891]], [[507, "Witch"], [506, "Warrior"]]),
    ],
    :final => [
      b("Tearing Beast, Dinah", "Behind the attic door. Losing to her is ending C", [[:sw, 505]], [268], [], [269]),
      b("White Rabbit Node", "Little Girl's Nightmare, only if you attack her", [[:sw, 173]], [275], [277], [276]),
      b("The Three Nightmares", "Little Girl's Nightmare, only if Meryphillia helps", [[:sw, 526]], [[342, "Bandersnatch"], [341, "Jub-Jub"], [343, "Jabberwock"]], [333, 250, 344]),
      b("Mary Ann", "Little Girl's Nightmare, siding with Red Hood", [[:sw, 520]], [279], [280]),
      b("Red Hood", "Little Girl's Nightmare, siding with Mary Ann", [[:sw, 519]], [281]),
      b("Grand Guignol", "Past The Throne of Winterbell: ending H", [[:sw, 1050]], [560, 562, 563]),
    ],
  }

  # Given by an event after the fight instead of dropped: item numbers.
  GIFTS = {
    "Beast of Distraction" => [197],
    "Bluebeard" => [221],
    "Monkey-Killing Crab" => [212],
    "Greedy Dog" => [216],
    "Mad Bird Jubjub" => [211, 292],
    "Old Knight William" => [209],
    "Pregnant Cake" => [202],
    "Great Grey Eagle Edith" => [205],
    "Bellcaller Bellman" => [203],
    "Beastclad Butcher" => [204],
    "Beast of Conceit" => [206],
    "Tanuki" => [218],
    "Frumious Bandersnatch" => [220],
    "Knights of the Cards" => [210],
    "The Deep Sea Knight" => [226],
    "Dean" => [207],
    "Boy Who Cried Wolf" => [223],
    "Beast of the Bright Star" => [208],
    "The nameless one" => [217],
    "Emperor and Empress" => [222],
    "Winnie-the-Pooh" => [225],
    "Farthest Beast Rascal" => [194],
    "The Seven Little Goats" => [199],
    "Snow Queen Gerda" => [230],
    "Queen of Torture Tools" => [224],
    "Bandersnatch" => [291],
    "Wicked Dragon Jabberwock" => [293],
    "Founding Doctor Florence" => [298],
    "White Unicorn Unis" => [300],
    "White Lion Leiden" => [301],
  }

  def self.enemies(boss); boss.enemies; end

  def self.beaten?(boss)
    boss.records.any? { |kind, id, n| kind == :sw ? $game_switches[id] : $game_variables[id] >= n }
  end

  # [made a covenant with them, keep them locked up]
  PEOPLE = {
    "Lizard Bill" => [169, 188], "Foolish Bird Dodo" => [196, 195], "Caterpillar Shisha" => [71, 203],
    "The Duchess" => [216, 220], "Tweedledum and Dee" => [591, 226], "Queen Lorina" => [384, 382],
    "Haigha the March Rabbit" => [nil, 402], "The Dormouse" => [nil, 403],
    "Griffin Knight Griffy" => [nil, 412], "Mock Turtle" => [419, 418], "Demonbeast Victoria" => [432, nil],
    "Bandersnatch" => [456, 603], "Mad Bird Jubjub" => [460, 602], "Wicked Dragon Jabberwock" => [464, 604],
    "Red Idol Prickett" => [634, nil], "Wolris" => [548, 550], "Zoa" => [nil, 562], "Secret Princess Kuti" => [556, 555],
    "Doctor Blackwell" => [nil, 902], "Dissolution Queen Sho" => [912, 911], "Snow Queen Gerda" => [nil, 914],
    "White Unicorn Unis" => [nil, 939], "White Lion Leiden" => [nil, 942],
  }

  def self.state(boss)
    return :beaten if beaten?(boss)
    covenant, jailed = PEOPLE[boss.name]
    return :jailed if jailed && $game_switches[jailed]
    covenant && $game_switches[covenant] ? :covenant : :open
  end

  # Beaten and total. The people and the last fights aren't part of it: you
  # can avoid the first, and no story has all of the others.
  def self.count
    all = BOSSES[:story] + BOSSES[:optional] + BOSSES[:spirits]
    [all.count { |x| beaten?(x) }, all.size]
  end

  #--------------------------------------------------------------------------
  # * HP, weaknesses and drops, from the game's own enemies
  #--------------------------------------------------------------------------
  def self.enemy(id)
    Game_Enemy.new(0, id)   # with your difficulty stage applied
  end

  def self.number(n)
    n.to_i.to_s.reverse.scan(/\d{1,3}/).join(",").reverse
  end

  def self.hp_text(boss)
    list = enemies(boss)
    text = if list.size == 1 then number(enemy(list[0]).mhp)
           elsif list[0].is_a?(Array) then list.map { |id, n| "#{n} #{number(enemy(id).mhp)}" }.join(", ")
           else list.map { |id| number(enemy(id).mhp) }.join(" + ")
           end
    boss.refills.each { |id| text += ", then a new form with #{number(enemy(id).mhp)}" }
    if boss.refills.size > 1   # "then forms with 1, 2 and 3"
      text = text.sub("then a new form", "then forms").gsub(", then a new form with", ",")
      text = text.sub(/, (?=[\d,]+\z)/, " and ")
    end
    text
  end

  ELEMENTS = { 1 => "Physical", 3 => "Fire", 4 => "Ice", 5 => "Lightning", 9 => "Light", 10 => "Dark",
               13 => "Beast-slaying", 14 => "Jabberwock-slaying", 19 => "Rapiers" }

  # Every enemy id of the fight with a short name for the one it counts for.
  def self.parts(boss)
    (enemies(boss).map { |e| e.is_a?(Array) ? e : [e, "1st form"] } +
      boss.refills.map { |e| [e, "last form"] } + boss.forms.map { |e| [e, "later form"] })
  end

  # Elements whose damage passes the block: "Fire, Ice (Sage, Soldier)".
  def self.elements_text(boss)
    list = parts(boss)
    ELEMENTS.map do |el, element|
      hit = list.select { |id, _| yield enemy(id).element_rate(el) }
      next if hit.empty?
      names = hit.map { |_, n| n }.uniq
      hit.size == list.size ? element : "#{element} (#{names.join(', ')})"
    end.compact.join(", ")
  end

  def self.weak_text(boss)
    weak = elements_text(boss) { |r| r > 1.0 }
    weak.empty? ? "Nothing special" : weak
  end

  def self.resist_text(boss)
    resist = elements_text(boss) { |r| r < 1.0 && r > 0.0 }
    immune = elements_text(boss) { |r| r <= 0.0 }
    parts = []
    parts << resist                if resist != ""
    parts << "Immune to #{immune}" if immune != ""
    parts.empty? ? "Nothing" : parts.join(". ")
  end

  # What it always drops, as [name, how many].
  def self.drops(boss)
    found = Hash.new(0)
    ids = boss.refills.empty? ? enemies(boss).map { |e| e.is_a?(Array) ? e[0] : e } : [boss.refills.last]
    ids.each do |id|
      $data_enemies[id].drop_items.each do |d|
        next unless d.kind > 0 && d.denominator == 1
        item = [nil, $data_items, $data_weapons, $data_armors][d.kind][d.data_id]
        found[short(item.name)] += 1 if item
      end
    end
    (GIFTS[boss.name] || []).each { |id| found[short($data_items[id].name)] += 1 }
    found.to_a
  end

  # "Fairy Tale [Peter Pan]" as "Peter Pan (fairy tale)".
  def self.short(name)
    name =~ /\A(Fairy|Folk) Tale \[(.+)\]/ ? "#{$2.strip} (#{$1.downcase} tale)" : name
  end

  def self.drops_text(boss)
    list = drops(boss).map { |n, c| c > 1 ? "#{n} ×#{c}" : n }
    list.empty? ? "Nothing for certain" : list.join(", ")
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
# ** Window_BossSummary
#==============================================================================
class Window_BossSummary < Window_Base
  def initialize
    super(0, 0, Graphics.width, fitting_height(1))
  end

  def set(hiding)
    contents.clear
    beaten, total = BossTracker.count
    change_color(normal_color)
    draw_text(0, 0, contents_width, line_height, "Beaten #{beaten} / #{total}")
    change_color(system_color)
    draw_text(0, 0, contents_width - 30, line_height, "Enter: lead me there", 1) if defined?(RouteFinder)
    draw_text(0, 0, contents_width, line_height, hiding ? "Shift: show beaten" : "Shift: hide beaten", 2)
    change_color(normal_color)
  end
end

#==============================================================================
# ** Window_BossPages
#==============================================================================
class Window_BossPages < Window_HorzCommand
  def window_width; Graphics.width; end
  def col_max;      BossTracker::PAGES.size; end

  def make_command_list
    BossTracker::PAGES.each { |label, sym| add_command(label, sym) }
  end

  # Up/Down belong to the list below.
  def cursor_down(wrap = false); end
  def cursor_up(wrap = false);   end
  def cursor_pagedown;           end
  def cursor_pageup;             end

  def process_handling;          end   # nor Enter: there's nothing to open
end

#==============================================================================
# ** Window_BossDetails - five lines about the chosen boss
#==============================================================================
class Window_BossDetails < Window_Base
  LABEL = 88   # width of the "Where" column

  def initialize
    super(0, 0, Graphics.width, fitting_height(5))
  end

  def set_text(text); end   # what a list calls on its help window
  def clear; contents.clear; end

  def boss=(boss)
    contents.clear
    return unless boss
    contents.font.size = 20
    [["Where", boss.where], ["HP", BossTracker.hp_text(boss)], ["Weak to", BossTracker.weak_text(boss)],
     ["Resists", BossTracker.resist_text(boss)], ["Drops", BossTracker.drops_text(boss)]].each_with_index do |(label, text), i|
      change_color(system_color)
      draw_text(0, i * line_height, LABEL, line_height, label)
      change_color(normal_color)
      draw_text(LABEL, i * line_height, contents_width - LABEL, line_height, fit(text))
    end
  end

  # A list that's too long for the line ends in "and more".
  def fit(text)
    return text if contents.text_size(text).width <= contents_width - LABEL
    list = text.split(", ")
    list.pop while list.size > 1 && contents.text_size(list.join(", ") + " and more").width > contents_width - LABEL
    list.join(", ") + " and more"
  end
end

#==============================================================================
# ** Window_BossList
#==============================================================================
class Window_BossList < Window_Selectable
  STATES = { :beaten => "Beaten", :covenant => "Covenant", :jailed => "Locked up", :open => "" }

  def initialize(y, height)
    @bosses = []
    super(0, y, Graphics.width, height)
  end

  def bosses=(list)
    @bosses = list
    self.oy = 0
    create_contents    # as tall as this list
    refresh
    select(0)
  end

  def item_max; @bosses ? @bosses.size : 0; end
  def boss;     @bosses[index];             end

  def draw_item(index)
    boss  = @bosses[index]
    state = BossTracker.state(boss)
    rect  = item_rect_for_text(index)
    change_color(normal_color)
    change_color(Color.new(140, 220, 150)) if state == :beaten || state == :covenant
    draw_text(rect.x, rect.y, 24, rect.height, state == :open || state == :jailed ? BossTracker::TODO_MARK : BossTracker::DONE_MARK)
    draw_text(rect.x + 28, rect.y, rect.width - 128, rect.height, boss.name)
    draw_text(rect, STATES[state], 2)
    change_color(normal_color)
  end

  def update_help
    @help_window.boss = @bosses[index]
  end

  # Left/Right belong to the pages above.
  def cursor_right(wrap = false); end
  def cursor_left(wrap = false);  end
end

#==============================================================================
# ** Scene_BossTracker
#==============================================================================
class Scene_BossTracker < Scene_MenuBase
  def start
    super
    @summary_window = Window_BossSummary.new
    @summary_window.viewport = @viewport
    @pages_window = Window_BossPages.new(0, @summary_window.height)
    @pages_window.viewport = @viewport
    @details_window = Window_BossDetails.new
    @details_window.viewport = @viewport
    @details_window.y = Graphics.height - @details_window.height
    y = @pages_window.y + @pages_window.height
    @list_window = Window_BossList.new(y, @details_window.y - y)
    @list_window.viewport = @viewport
    @list_window.help_window = @details_window
    @list_window.set_handler(:cancel, method(:return_scene))
    @list_window.set_handler(:ok,     method(:lead_there)) if defined?(RouteFinder)
    @hiding = false
    show
    @list_window.activate
  end

  def lead_there
    target = BossTracker.route_target(@list_window.boss)
    if target
      RouteFinder.guide = target
      SceneManager.goto(Scene_Map)
    else
      Sound.play_buzzer
      @list_window.activate
    end
  end

  def show
    @page = @pages_window.current_symbol
    @summary_window.set(@hiding)
    list = BossTracker::BOSSES[@page]
    @list_window.bosses = @hiding ? list.reject { |x| BossTracker.beaten?(x) } : list
  end

  def update
    super
    return if scene_changing?
    if Input.trigger?(:A)   # :A is Shift
      Sound.play_cursor
      @hiding = !@hiding
      show
    elsif @page != @pages_window.current_symbol
      show
    end
  end
end

#==============================================================================
# ** Hooks
#==============================================================================
class << Input
  alias bosstracker_input_update update
  def update
    bosstracker_input_update
    BossTracker.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias bosstracker_update update
  def update
    bosstracker_update
    bosstracker_check_open
  end

  def bosstracker_check_open
    return unless BossTracker.requested?
    return BossTracker.clear_request if scene_changing?
    if $game_map.interpreter.running? || $game_message.busy?
      BossTracker.clear_request   # not during cutscenes / events
      return
    end
    return if $game_player.moving?     # wait until the step finishes
    BossTracker.clear_request
    Sound.play_ok
    SceneManager.call(Scene_BossTracker)
  end
end
