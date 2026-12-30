#==============================================================================
# ** Quest Tracker                            BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press Shift+F3 on the map for a screen with:
#    - your SEN, deaths, how far the story is and how many tales you've
#      returned
#    - What now?: your next main boss and two others you could do, urgent
#      warnings, souls you left behind, and tales you can get or return.
#      With the Route Finder mod it only shows what you can get to
#    - Warnings: things you're about to lose for good, and how to avoid it
#    - Covenants: whose covenant you have, at which level, what the next
#      one costs, and who is lost
#    - Tales: where to find each of the 31 tales for the Fairy Tale
#      Archive, and which ones you've returned, carry or missed
#    - At 0 SEN: the talks you can only have at 0 SEN. The hidden route
#      needs them (see Ending Tracker)
#
#    A short banner also tells you on the map when a warning turns urgent,
#    meaning your very next steps could cause it.
#
#    It only reads your progress. It never changes anything.
#
#  SPOILERS
#    All tabs name characters and places you may not have reached yet.
#
#  CONTROLS
#    Left/Right tab    Up/Down pick a line (details at the bottom)    Esc close
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module QuestTracker
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  OPEN_KEY = 0x72   # used with Shift (Windows key code); 0x72 = F3 (plain F3 is Item Giver)
  ALERTS   = true   # show a banner on the map when a warning turns urgent

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Settings come from the Mod Menu when it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  #--------------------------------------------------------------------------
  # * The game's own progress
  #--------------------------------------------------------------------------
  def self.sw(id);  $game_switches[id];  end
  def self.var(id); $game_variables[id]; end
  def self.any?(ids); ids.any? { |i| sw(i) }; end

  def self.sen;    var(38); end
  def self.deaths; var(39); end
  def self.steps;  var(11); end   # 進行度: bosses and milestones of the story
  def self.tales;  var(46); end   # returned to the Fairy Tale Archive

  LAST_STEP = 10   # the attic door opens then
  JUBJUB    = [459, 602]   # beaten, locked up

  #--------------------------------------------------------------------------
  # * Covenants. Each has three levels, paid with souls.
  #--------------------------------------------------------------------------
  # name, variable with the level, switch while you have it, switches when
  # they're dead or worse, switch when they're locked up, what the levels
  # cost, how to get it (two lines)
  Covenant = Struct.new(:name, :level, :made, :lost, :jailed, :costs, :how)
  COVENANTS = [
    Covenant.new("Node",            68,  157, [173],           nil, [1_000, 3_000, 7_000],
      "Library Dream, once the story has moved on a step.\nTalk to her a few times."),
    Covenant.new("Lizard Bill",     69,  169, [187, 191],      188, [3_000, 7_000, 10_000],
      "Serpent God's Altar, Ripon Grand Cathedral. Hold the\nladder for him, then keep talking to him."),
    Covenant.new("Dodo",            70,  196, [194, 200],      195, [2_000, 6_000, 10_000],
      "Pond of Bloody Tears. Talk to him, rest at a bonfire\nand come back. Leave his flock alone."),
    Covenant.new("Shisha",          71,  71,  [204, 208, 209], 203, [4_000, 8_000, 10_000],
      "Caterpillar's Spot, Spore Forest. Introduce yourself,\nleave the area and come back."),
    Covenant.new("The Duchess",     72,  216, [215],           220, [6_000, 12_000, 18_000],
      "Dinner Party, Duchess' Mansion. Give her Unseen\nPepper, then meat such as Chicken. Eat along."),
    Covenant.new("Dum and Dee",     100, 591, [227, 228, 596], 226, [8_500, 9_000, 9_500],
      "Twins' Room, Mental Ward. Talk to them before and\nafter you beat Edith."),
    Covenant.new("Queen Lorina",    73,  384, [381],           382, [10_000, 20_000, 30_000],
      "Queen's Chamber, Red Castle Frissel, once the three\nknights are beaten. Keep talking to her."),
    Covenant.new("Hatta the Hatter", 74, 397, [399, 479],           398, [9_000, 9_000, 9_000],
      "Endless Tea Party. Answer \"I'm going to Alice\" and\nkeep talking to him."),
    Covenant.new("Mock Turtle",     75,  419, [417, 424, 162],      418, [6_000, 7_000, 8_000],
      "Sea Turtle Restaurant, Beach of Grief. Talk twice\nand choose \"Calm her\"."),
    Covenant.new("Victoria",        76,  432, [430],           nil, [10_000, 12_000, 15_000],
      "Abandoned Station Hanover. Clasp her hand, then light\na bonfire in Queensland and come back."),
    Covenant.new("Jubjub",          77,  460, [459],           602, [20_000, 35_000, 50_000],
      "Jubjub's Nest, on top of the Sick Clock Tower. Come\nwith more than 30 SEN and don't attack it."),
    Covenant.new("Bandersnatch",    78,  456, [454],           603, [20_000, 35_000, 50_000],
      "Beat it in the Fuming Forest, then talk to it twice\nin its dwelling there."),
    Covenant.new("Jabberwock",      79,  464, [463],           604, [20_000, 35_000, 50_000],
      "Riverside, Carroll River. Come with more than 30 SEN\nand don't attack it."),
    Covenant.new("Prickett",        113, 634, [449, 450],      nil, [1_000, 3_000, 7_000],
      "Red Room, the Queen's Castle in Queensland. Keep\ntalking to her."),
    Covenant.new("Wolris",          81,  548, [549, 567, 566], 550, [25_000, 60_000, 90_000],
      "Walrus' Dwelling, Oysters' Rotted Sea. Talk twice,\nthen wear the Deep Sea Knight's Helm."),
    Covenant.new("Kuti",            82,  556, [554, 574],      555, [250_000, 500_000, 1_000_000],
      "House for the Princess, at the bottom of the Deep\nSea. Talk to her twice."),
    Covenant.new("Sho",             887, 912, [910],           911, [250_000, 500_000, 1_000_000],
      "Mountains of Madness, near Winterbell. Talk to her\ntwice."),
  ]

  def self.covenant(name); COVENANTS.find { |c| c.name == name }; end

  # :lost, :jailed, :made or :open
  def self.covenant_state(c)
    return :lost   if any?(c.lost)
    return :jailed if c.jailed && sw(c.jailed)
    sw(c.made) || var(c.level) > 0 ? :made : :open
  end

  def self.made?(name, level = 0)
    c = covenant(name)
    covenant_state(c) == :made && var(c.level) >= level
  end

  def self.number(n)
    n.to_s.reverse.scan(/\d{1,3}/).join(",").reverse
  end

  def self.covenant_text(c)
    return c.how unless covenant_state(c) == :made
    level = var(c.level)
    level >= 3 ? "This covenant is at its highest level." : "Level #{level + 1} costs #{number(c.costs[level])} souls."
  end

  #--------------------------------------------------------------------------
  # * The 31 tales of the Fairy Tale Archive
  #--------------------------------------------------------------------------
  # item, event of its shelf there, switches after which it can't be had any
  # more, where it is (two lines)
  Tale = Struct.new(:item, :shelf, :gone, :how)
  ARCHIVE = 181   # its map
  SUMMON  = "\nOnly if you call %s by the door first."
  TALES = [
    Tale.new(194, 13, [491], "Beat Rascal in the Fairy Tale Archive itself, a room\nof the Library Dream."),
    Tale.new(186, 14, [],    "Three scraps, found in the Chaos Dungeon."),
    Tale.new(197, 15, [59],  "Beast of Distraction, Dodgson Bridge." + SUMMON % "the Ugly Duckling"),
    Tale.new(199, 16, [98],  "The Seven Little Goats in the Well, Liddell Cemetery."),
    Tale.new(195, 17, [],    "Grape Guardbeast in the Garden of the Heart, part of\nGriffy's story."),
    Tale.new(209, 18, [201], "Old Knight William, Spore Forest." + SUMMON % "the Knight in Armor"),
    Tale.new(202, 19, [76],  "Pregnant Cake, inside the Infinite Food." + SUMMON % "Hansel and Gretel"),
    Tale.new(212, 20, [493], "Monkey-Killing Crab, Billingsgate Fish Market. Chase\noff the Sly Monkey there first."),
    Tale.new(210, 21, [243], "Knights of the Cards, Red Castle Frissel." + SUMMON % "the Donkey King"),
    Tale.new(219, 22, [],    "Rabbit Knight Vernai has it. Help Vernai in the boss\nfights, or beat the knight."),
    Tale.new(203, 23, [78],  "Bellcaller Bellman, Billingsgate Wharf." + SUMMON % "Sinbad"),
    Tale.new(221, 24, [490], "Bluebeard, Torture Chambers."),
    Tale.new(224, 25, [],    "Pond of Bloody Tears. Only if you beat the boss there\nwith Red Hood, at 0 SEN: see the last tab."),
    Tale.new(204, 26, [83],  "Beastclad Butcher, Slaughterhouse." + SUMMON % "the Bremen band"),
    Tale.new(205, 27, [85],  "Great Grey Eagle Edith, Mental Ward." + SUMMON % "Iron Hans"),
    Tale.new(201, 28, [],    "A chest in the hidden part of the Fuming Forest."),
    Tale.new(207, 29, [91],  "The Dean, Ox Ward University." + SUMMON % "Catherine"),
    Tale.new(208, 30, [100], "Beast of the Bright Star, Sick Clock Tower." + SUMMON % "the Little Prince"),
    Tale.new(211, 31, [459], "Mad Bird Jubjub, on the Sick Clock Tower." + SUMMON % "Peter Pan"),
    Tale.new(214, 32, [],    "Lying in Lutwidge Town while your SEN is 0."),
    Tale.new(215, 33, [],    "Give Humpty Dumpty, by the Carroll River, souls until\nlevel 99. The bird that hatches has it."),
    Tale.new(206, 34, [89],  "Beast of Conceit, Carroll River." + SUMMON % "Patrasche"),
    Tale.new(216, 35, [495], "Greedy Dog, Carroll River."),
    Tale.new(217, 36, [496], "The boss of the Nameless Forest."),
    Tale.new(225, 37, [498], "Winnie-the-Pooh, Stuffed Toy Dump in Queensland."),
    Tale.new(218, 38, [497], "Tanuki, Fuming Forest."),
    Tale.new(222, 39, [438], "Emperor and Empress, Queen's Castle." + SUMMON % "Daddy-Long-Legs"),
    Tale.new(220, 40, [453], "Frumious Bandersnatch, Fuming Forest." + SUMMON % "Robin Hood"),
    Tale.new(213, 41, [],    "The Witch's House, by the Mental Ward. Talk to the\nvision there."),
    Tale.new(223, 42, [494], "Boy Who Cried Wolf, Ruined Brothel in Upper Lutwidge\nTown."),
    Tale.new(226, 43, [553], "The Deep Sea Knight, Deep Sea." + SUMMON % "Pinocchio"),
  ]

  # "Fairy Tale [Peter Pan]" as "Peter Pan"
  def self.tale_name(t)
    $data_items[t.item].name.sub(/\A(Fairy|Folk) Tale \[(.+)\]/) { $2 }.sub("Fairy Tale Scrap One", "Fairy Tale Scraps")
  end

  # :shelved, :carried, :missed or :open
  def self.tale_state(t)
    return :shelved if $game_self_switches[[ARCHIVE, t.shelf, "A"]]
    return :carried if $game_party.has_item?($data_items[t.item])
    return :missed  if t.item == 224 && sw(471) && !sw(473)                      # beaten without the talk
    return :missed  if t.item == 215 && sw(231) && !sw(233)                      # Humpty Dumpty is dead
    return :missed  if t.item == 195 && any?([411, 412]) && var(88) < 3          # so is Griffy, or locked up
    any?(t.gone) ? :missed : :open
  end

  #--------------------------------------------------------------------------
  # * Talks at 0 SEN
  #--------------------------------------------------------------------------
  ALICE_TALKS, RED_TALKS = 10, 9   # variables that count them
  ALICE_NEEDED, RED_NEEDED = 6, 10

  # name, map, event, switches that end the chance, story step that does,
  # switch it needs, where
  Talk = Struct.new(:name, :map, :event, :gone, :step, :needs, :how)
  TALKS = [
    Talk.new("Alice: Beach of Grief",       26,  30, [574], nil, nil, "Beach of Grief, near the middle of the west side.\nNot after it's flooded."),
    Talk.new("Alice: Carroll River",        31,  83, [], nil, nil, "Carroll River, in the east."),
    Talk.new("Alice: Croquet Grounds",      134, 27, [], nil, nil, "Croquet Grounds, Red Castle Frissel, at the top."),
    Talk.new("Alice: Ox Ward University",   155, 77, [], nil, nil, "Ox Ward University, the second area."),
    Talk.new("Alice: Endless Tea Party",    156, 44, [], nil, nil, "Endless Tea Party."),
    Talk.new("Alice: Circus Tent",          174, 6,  [], nil, nil, "Circus Tent, Queensland."),
    Talk.new("Red Hood: Lutwidge Town",     2,   58, [182], 2, nil, "The first one: all others need it. Come here with\n0 SEN before the story's second step."),
    Talk.new("Red Hood: Rabbit Hole",       53,  66, [], 3, nil, "Rabbit Hole, before the story's third step."),
    Talk.new("Red Hood: Liddell Cemetery",  33,  23, [], 3, nil, "Liddell Cemetery, before the story's third step."),
    Talk.new("Red Hood: Ripon Cathedral",   34,  74, [41], nil, nil, "Ripon Grand Cathedral, before you pull the lever in\nthe Crypt."),
    Talk.new("Red Hood: Pond of Tears",     65,  62, [471], nil, nil, "Pond of Bloody Tears: enter the fight with the Queen\nof Torture Tools at 0 SEN."),
    Talk.new("Red Hood: Duchess' Mansion",  78,  83, [214], nil, nil, "Duchess' Mansion, before the Duchess loses her cook."),
    Talk.new("Red Hood: Fish Market",       91,  22, [78], nil, nil, "Billingsgate Fish Market, before you beat Bellman."),
    Talk.new("Red Hood: Slaughterhouse",    95,  35, [83], nil, nil, "Slaughterhouse, before you beat the Butcher."),
    Talk.new("Red Hood: Carroll River",     31,  82, [89], nil, nil, "Carroll River, before you beat the Beast of Conceit."),
    Talk.new("Red Hood: Beach of Grief",    26,  32, [396, 557, 574], nil, nil, "Beach of Grief, before you talk to Wolris."),
    Talk.new("Red Hood: Garden of Heart",   35,  72, [241], nil, nil, "Garden of the Heart, before you get past the gate\nsoldiers."),
    Talk.new("Red Hood: Red Castle",        36,  17, [243], nil, nil, "Red Castle Frissel, before you beat the Knights of\nthe Cards."),
    Talk.new("Red Hood: Mushroom Village",  39,  153, [211], nil, nil, "Mushroom Village, before you beat the Giant House."),
    Talk.new("Red Hood: Ox Ward",           9,   47, [392], nil, nil, "Ox Ward University, before you solve the library's\nbookcase."),
    Talk.new("Red Hood: Ruined Brothel",    151, 38, [90], nil, nil, "Ruined Brothel, before you beat Jack the Ripper."),
    Talk.new("Red Hood: Fuming Forest",     126, 54, [453], nil, nil, "Fuming Forest, before you beat the Bandersnatch."),
    Talk.new("Red Hood: Tragic Hotel",      112, 11, [], nil, 573, "The Terrible Tragic Hotel, Ship Graveyard, when her\nstory there has started."),
  ]

  def self.talk_state(t)
    first = t.map == 2
    return :done if first ? var(RED_TALKS) > 0 : $game_self_switches[[t.map, t.event, "A"]]
    return :missed if any?(t.gone) || (t.step && steps >= t.step)
    return :missed if !first && t.name =~ /\ARed/ && var(RED_TALKS) == 0 && talk_state(TALKS.find { |x| x.map == 2 }) == :missed
    :open
  end

  #--------------------------------------------------------------------------
  # * Points of no return: title, details, shown?, urgent?
  #--------------------------------------------------------------------------
  Warning = Struct.new(:id, :title, :text, :shown, :urgent)
  WARNINGS = [
    Warning.new(:jubjub, "Jubjub: before the story's 10th step",
      "If it's neither beaten nor locked up by then, your\nnext rest at a bonfire loses nearly everyone.",
      lambda { !any?(JUBJUB) && !sw(484) }, lambda { steps >= LAST_STEP - 1 }),
    Warning.new(:shisha, "Shisha: don't smoke five times",
      "Shisha dies at your next rest once you've smoked 5\ntimes together, have level 3 and are 6 steps in.",
      lambda { made?("Shisha") && var(67) >= 2 }, lambda { var(67) >= 4 }),
    Warning.new(:dodo, "Dodo: leave his flock alone",
      "Once you've killed 10 of the animals around him, he\nturns into a beast. So far: %d.",
      lambda { [:open, :made].include?(covenant_state(covenant("Dodo"))) && var(58).between?(1, 9) }, lambda { var(58) >= 8 }),
    Warning.new(:bill, "Bill: how you answer him",
      "At level 3 he tells you a secret. \"You sicken me\"\nloses him. So does turning down his lunch box.",
      lambda { made?("Lizard Bill", 2) && !sw(190) }, lambda { var(69) >= 3 }),
    Warning.new(:duchess, "The Duchess: bring meat to dinner",
      "She wants Chicken, Christmas Chicken or Goat Meat.\nBringing her Dodo loses him, no meat is a fight.",
      lambda { covenant_state(covenant("The Duchess")) == :open && !any?([217, 218, 219, 221]) && steps >= 1 },
      lambda { sw(213) }),
    Warning.new(:dormouse, "The Dormouse: not everyone locked up",
      "With everybody in your dungeon at the same time, she\nkills them all at your next rest.",
      lambda { sw(403) && !any?([401, 170]) && prisoners >= 8 }, lambda { prisoners >= PRISONERS.size - 2 }),
    Warning.new(:kuti, "Kuti: she won't stay locked up",
      "At the story's 10th step your next rest sets her\nloose.",
      lambda { sw(568) && !any?([554, 569]) }, lambda { steps >= LAST_STEP - 1 }),
    Warning.new(:sen30, "SEN: nobody understands you at 30",
      "At 30 or less you can't talk to anyone or raise\ncovenants. Prescription Drugs give 30 back.",
      lambda { sen.between?(31, 60) }, lambda { sen <= 40 }),
    Warning.new(:sen0, "SEN: at 0 corpses are gone",
      "Many people become enemies too. But some talks only\nhappen now: see the last tab.",
      lambda { sen.between?(1, 30) }, lambda { sen <= 10 }),
  ]

  # The dungeon's prisoners the Dormouse's rampage needs.
  PRISONERS = [641, 642, 188, 195, 203, 220, 226, 234, 382, 398, 403, 402, 412, 418, 643, 902]
  def self.prisoners; PRISONERS.count { |i| sw(i) }; end

  # The warnings that count right now, urgent ones first: [warning, urgent?]
  def self.warnings
    rows = WARNINGS.select { |w| w.shown.call }.map { |w| [w, w.urgent.call] }
    rows.select { |r| r[1] } + rows.reject { |r| r[1] }
  end

  #--------------------------------------------------------------------------
  # * Lines for each tab: [text, state text, colour, details]
  #--------------------------------------------------------------------------
  TABS = [["What now?", :now], ["Warnings", :warnings], ["Covenants", :covenants], ["Tales", :tales], ["At 0 SEN", :talks]]

  STATES = {
    :open    => ["Not yet",   :plain], :lost    => ["Lost",     :bad],  :jailed => ["Locked up", :bad],
    :shelved => ["Returned",  :good],  :carried => ["With you", :good], :missed => ["Missed",    :bad],
    :done    => ["Done",      :good],
  }

  def self.rows(tab)
    case tab
    when :now
      @now = now_rows
      @now.map { |r| r[0, 4] }
    when :warnings
      list = warnings.map { |w, now| [w.title, now ? "Now!" : "Later", now ? :bad : :plain, w.text.sub("%d", var(58).to_s)] }
      list.empty? ? [["Nothing is at risk right now", "", :good, "Check again after your next boss."]] : list
    when :covenants
      COVENANTS.map do |c|
        state = covenant_state(c)
        text, color = state == :made ? ["Level #{var(c.level)}", :good] : STATES[state]
        [c.name, text, color, covenant_text(c)]
      end
    when :tales
      TALES.map { |t| text, color = STATES[tale_state(t)]; [tale_name(t), text, color, t.how] }
    when :talks
      count = [["Talks with Alice", "#{var(ALICE_TALKS)} / #{ALICE_NEEDED}", var(ALICE_TALKS) >= ALICE_NEEDED ? :good : :plain,
                "All six are needed for the hidden route. They stay,\nunless the Beach of Grief is flooded."],
               ["Talks with Red Hood", "#{var(RED_TALKS)} / #{RED_NEEDED}", var(RED_TALKS) >= RED_NEEDED ? :good : :plain,
                "Ten are needed for the hidden route. Most of them can\nbe missed."]]
      count + TALKS.map { |t| text, color = STATES[talk_state(t)]; [t.name, text, color, t.how] }
    end
  end

  #--------------------------------------------------------------------------
  # * What now?
  #--------------------------------------------------------------------------
  # The main bosses in a good order: name, switch once it's beaten, where,
  # what to know, when it makes sense
  Goal = Struct.new(:name, :done, :where, :note, :when)
  GOALS = [
    Goal.new("Headhunting Beast", 56, "Beheading Information Desk, from the Rabbit Hole.", "Weak to Fire. Break it when it sharpens its claws."),
    Goal.new("Beast of Distraction", 59, "Dodgson Bridge, from Lutwidge Town."),
    Goal.new("Old Knight William", 201, "The end of the Spore Forest."),
    Goal.new("Great Grey Eagle Edith", 85, "Isolation Room, Mental Ward."),
    Goal.new("Pregnant Cake", 76, "Inside the Infinite Food, below the Duchess' Mansion."),
    Goal.new("Knights of the Cards", 243, "Queen's Chamber, Red Castle Frissel."),
    Goal.new("Jack the Ripper", 90, "Upper Lutwidge Town, past the Ruined Brothel."),
    Goal.new("Beastclad Butcher", 83, "The end of the Slaughterhouse."),
    Goal.new("Dean", 91, "Dean's Room, Ox Ward University.", "Wear Edith's Ring, then solve the library's bookcase."),
    Goal.new("Beast of Conceit", 89, "Carroll River."),
    Goal.new("Queen of Torture Tools", 471, "Pond of Bloody Tears.", "Opens the Nameless Forest and Queensland."),
    Goal.new("Bellcaller Bellman", 78, "Billingsgate Wharf, past the Fish Market."),
    Goal.new("Beast of the Bright Star", 100, "Sick Clock Tower, through the Dean's Room."),
    Goal.new("Mad Bird Jubjub", 459, "On top of the Sick Clock Tower.", "Before the story's 10th step.", lambda { !sw(602) }),
    Goal.new("Frumious Bandersnatch", 453, "Fuming Forest."),
    Goal.new("Emperor and Empress", 438, "Queen's Castle, Queensland."),
    Goal.new("Giant House", 211, "Past the Mushroom Village, at 0 SEN.", nil, lambda { sen <= 0 }),
    Goal.new("The Deep Sea Knight", 553, "Deep Sea, below the Ship Graveyard.", "The strongest of them."),
  ]
  # Tales that aren't simply there to get, and when they are.
  TALES_WHEN = { 214 => lambda { sen <= 0 }, 224 => lambda { false }, 195 => lambda { var(88) >= 2 },
                 215 => lambda { false }, 219 => lambda { false }, 186 => lambda { false } }
  OTHERS, NEAR = 2, 4     # how many other bosses and tales to show

  # [text, state text, colour, details, where the Route Finder leads you]
  def self.now_rows
    list = warnings.select { |r| r[1] }.map { |w, _| [w.title, "Now!", :bad, w.text.sub("%d", var(58).to_s), nil] }
    if sw(69) && defined?(RouteFinder) && RouteFinder.souls
      list << ["Pick up your #{number(var(19))} lost souls", "", :plain, "If you die again before that, they're gone.", RouteFinder.souls]
    end
    carried = TALES.select { |t| tale_state(t) == :carried }
    carried.each { |t| list << ["Return #{tale_name(t)}", "Tale", :good, "Put it on its shelf in the Fairy Tale Archive, Library\nDream. You get a Dream Soul for it.", tale_target(t)] }
    if steps >= LAST_STEP
      list << ["The attic door is open", "Ending", :good, "You can finish the story now. Each ending needs\nsomething else, so check before you go in.", nil]
    end
    left  = GOALS.reject { |g| sw(g.done) || (g.when && !g.when.call) }
    tales = TALES.select { |t| tale_state(t) == :open && (TALES_WHEN[t.item].nil? || TALES_WHEN[t.item].call) && left.none? { |g| t.gone.include?(g.done) } }
    goals = Hash[left.map { |g| [g, boss_target(g.name)] } + tales.map { |t| [t, tale_target(t)] }]
    ways  = reach(goals.values.compact.uniq)
    if defined?(RouteFinder)
      ready = left.select { |g| (ways[goals[g]] || [:none])[0] == :open }
      tales = tales.select { |t| (ways[goals[t]] || [:none])[0] == :open }.sort_by { |t| [ways[goals[t]][1], t.shelf] }
      left  = ready + (ready.empty? ? left : [])
    else
      tales = []      # without its map there's no telling which ones you can get to
    end
    left.first(1 + OTHERS).each_with_index do |g, i|
      shut = defined?(RouteFinder) && (ways[goals[g]] || [:none])[0] != :open
      list << [i == 0 ? "Next main boss: #{g.name}" : "Or: #{g.name}", shut ? "Not open yet" : "Boss", :plain, boss_help(g), goals[g]]
    end
    tales.first(NEAR).each { |t| list << ["Tale: #{tale_name(t)}", "Tale", :plain, t.how, goals[t]] }
    list.empty? ? [["Nothing left on the list", "", :good, "The Ending Tracker mod shows what each ending needs.", nil]] : list
  end

  # Where it is, and the tale it has for you if you call someone first.
  def self.boss_help(g)
    tale = TALES.find { |t| t.gone.include?(g.done) && tale_state(t) == :open && t.how =~ /Only if you call (.+) by the door/ }
    call = tale && "For its tale, call #{tale.how[/Only if you call (.+) by the door/, 1]} by the door first."
    [g.where, g.note || call].compact.join("\n")
  end

  def self.boss_target(name)
    i = defined?(RouteFinder) && RouteFinder::BOSSES.index { |b| b[0] == name }
    i ? [:b, i] : nil
  end

  def self.tale_target(t)
    i = defined?(RouteFinder) && RouteFinder::TALES.index { |x| x.item == t.item }
    i ? [:tale, i] : nil
  end

  # Which of these the Route Finder knows an open way to, from here or from a
  # bonfire you've lit: { target => [:open or :closed, how many exits] }
  def self.reach(targets)
    return {} unless defined?(RouteFinder)
    found = {}
    away  = targets.reject { |t| RouteFinder.here?(t) && found[t] = [:open, 0] }
    goals = Hash[away.map { |t| [t, RouteFinder.goal(t)] }]
    ways  = RouteFinder.search_all(RouteFinder.from_here, goals.values.uniq, true)
    away.each do |t|
      path = ways[goals[t]]
      near = path ? nil : RouteFinder.from_bonfire(t)
      found[t] = path ? [:open, path.size] : near ? [:open, near[1].size + 50] : [:closed, 0]
    end
    found
  end

  #--------------------------------------------------------------------------
  # * Banner when a warning turns urgent. What's already urgent when a game
  #   is loaded or started doesn't pop up.
  #--------------------------------------------------------------------------
  def self.check_alerts
    now = warnings.select { |r| r[1] }.map { |r| r[0] }
    fresh = @known ? now.reject { |w| @known.include?(w.id) } : []
    @known = now.map(&:id)
    QuestBanner.show("! " + fresh[0].title) if fresh[0] && opt(:ALERTS)
  end

  def self.forget_alerts; @known = nil; end

  # What the Route Finder mod can lead you to for row i of a tab, or nil.
  def self.route_target(tab, i)
    return nil unless defined?(RouteFinder)
    return @now && @now[i] && @now[i][4] if tab == :now
    if tab == :tales
      n = RouteFinder::TALES.index { |t| t.item == TALES[i].item }
      return n && [:open, :carried].include?(tale_state(TALES[i])) ? [:tale, n] : nil
    end
    talk = tab == :talks && i >= 2 ? TALKS[i - 2] : nil   # the first two rows are the counts
    return nil unless talk && talk_state(talk) == :open
    zone = RouteFinder::ZONES.find { |_, maps| maps.include?(talk.map) }
    zone && [:zone, zone[0]]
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
# ** QuestBanner - a warning at the top of the map for about 4 seconds
#==============================================================================
module QuestBanner
  WIDTH, HEIGHT, Y, FRAMES = 520, 40, 12, 240

  def self.show(text)
    @text, @timer, @drawn = text, FRAMES, false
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
      b.fill_rect(0, 0, WIDTH, HEIGHT, Color.new(0, 0, 0, 190))
      b.font.size = 22
      b.font.outline = true
      b.font.out_color = Color.new(0, 0, 0, 230)
      b.font.color = Color.new(255, 190, 90)
      b.draw_text(8, 0, WIDTH - 16, HEIGHT, @text, 1)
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
# ** Window_QuestSummary - SEN, deaths, story, tales
#==============================================================================
class Window_QuestSummary < Window_Base
  def initialize
    super(0, 0, Graphics.width, fitting_height(1))
    w = contents_width / 4
    [["SEN", QuestTracker.sen], ["Deaths", QuestTracker.deaths],
     ["Story", "#{QuestTracker.steps} / #{QuestTracker::LAST_STEP}"],
     ["Tales", "#{QuestTracker.tales} / #{QuestTracker::TALES.size}"]].each_with_index do |(label, value), i|
      change_color(system_color)
      draw_text(i * w, 0, w - 16, line_height, label)
      change_color(normal_color)
      draw_text(i * w, 0, w - 16, line_height, value.to_s, 2)
    end
  end
end

#==============================================================================
# ** Window_QuestTabs
#==============================================================================
class Window_QuestTabs < Window_HorzCommand
  def window_width; Graphics.width; end
  def col_max;      QuestTracker::TABS.size; end

  def make_command_list
    QuestTracker::TABS.each { |label, sym| add_command(label, sym) }
  end

  # Up/Down belong to the list below.
  def cursor_down(wrap = false); end
  def cursor_up(wrap = false);   end
  def process_handling;          end   # nor Enter: there's nothing to open
end

#==============================================================================
# ** Window_QuestList
#==============================================================================
class Window_QuestList < Window_Selectable
  attr_reader :tab

  def initialize(y, height)
    @rows = []
    super(0, y, Graphics.width, height)
  end

  def tab=(tab)
    return if @tab == tab
    @tab  = tab
    @rows = QuestTracker.rows(tab)
    create_contents
    refresh
    self.oy = 0
    select(0)
  end

  def item_max; @rows ? @rows.size : 0; end

  COLORS = { :good => [140, 220, 150], :bad => [255, 140, 120] }

  def draw_item(index)
    text, state, color, _ = @rows[index]
    rect = item_rect_for_text(index)
    change_color(normal_color)
    draw_text(rect.x, rect.y, rect.width - 104, rect.height, text)
    change_color(Color.new(*COLORS[color])) if COLORS[color]
    draw_text(rect, state, 2)
    change_color(normal_color)
  end

  def update_help
    row = @rows[index]
    lead = QuestTracker.route_target(@tab, index) ? "\nEnter: lead me there" : ""
    text = row ? row[3] : ""
    text += "\n" if !lead.empty? && !text.include?("\n")
    @help_window.set_text(text + lead)
  end

  # Left/Right belong to the tabs above.
  def cursor_right(wrap = false); end
  def cursor_left(wrap = false);  end
end

#==============================================================================
# ** Scene_QuestTracker
#==============================================================================
class Scene_QuestTracker < Scene_MenuBase
  def start
    super
    @summary_window = Window_QuestSummary.new
    @summary_window.viewport = @viewport
    @tabs_window = Window_QuestTabs.new(0, @summary_window.height)
    @tabs_window.viewport = @viewport
    @help_window = Window_Help.new(defined?(RouteFinder) ? 3 : 2)
    @help_window.viewport = @viewport
    @help_window.y = Graphics.height - @help_window.height
    y = @tabs_window.y + @tabs_window.height
    @list_window = Window_QuestList.new(y, @help_window.y - y)
    @list_window.viewport = @viewport
    @list_window.help_window = @help_window
    @list_window.set_handler(:cancel, method(:return_scene))
    @list_window.set_handler(:ok,     method(:lead_there)) if defined?(RouteFinder)
    @list_window.tab = @tabs_window.current_symbol
    @list_window.activate
  end

  def lead_there
    target = QuestTracker.route_target(@list_window.tab, @list_window.index)
    if target
      RouteFinder.guide = target
      SceneManager.goto(Scene_Map)
    else
      Sound.play_buzzer
      @list_window.activate
    end
  end

  def update
    super
    return if scene_changing?
    @list_window.tab = @tabs_window.current_symbol
  end
end

#==============================================================================
# ** Hooks
#==============================================================================
class << Input
  alias questtracker_input_update update
  def update
    questtracker_input_update
    QuestTracker.poll_key rescue nil
  end
end

class << Graphics
  alias questtracker_graphics_update update
  def update
    QuestBanner.update rescue nil
    questtracker_graphics_update
  end
end

class << DataManager
  alias questtracker_create_game_objects create_game_objects
  def create_game_objects
    questtracker_create_game_objects
    QuestTracker.forget_alerts
  end

  alias questtracker_extract_save_contents extract_save_contents
  def extract_save_contents(contents)
    questtracker_extract_save_contents(contents)
    QuestTracker.forget_alerts
  end
end

class Scene_Map < Scene_Base
  alias questtracker_update update
  def update
    questtracker_update
    questtracker_check_open
    QuestTracker.check_alerts if Graphics.frame_count % 30 == 0 && !$game_map.interpreter.running?
  end

  def questtracker_check_open
    return unless QuestTracker.requested?
    return QuestTracker.clear_request if scene_changing?
    if $game_map.interpreter.running? || $game_message.busy?
      QuestTracker.clear_request      # not during cutscenes / events
      return
    end
    return if $game_player.moving?    # wait until the step finishes
    QuestTracker.clear_request
    Sound.play_ok
    SceneManager.call(Scene_QuestTracker)
  end
end
