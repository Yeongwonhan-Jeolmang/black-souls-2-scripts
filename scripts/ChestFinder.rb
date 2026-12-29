#==============================================================================
# ** Chest Finder                             BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    - Puts a bouncing arrow over every unopened chest (gold) and over every
#      glowing pickup and unsearched corpse (blue) on the map you're in.
#    - A small counter in the top right corner shows how many are left on
#      this map, and how far the nearest one is.
#    - Press F6 on the map for a list of every zone and how many chests
#      and pickups are still there.
#    - With the Route Finder mod, press Enter on the first row and it leads
#      you to the nearest one you're missing, or on a zone for the nearest
#      one in that zone. Press Enter there again to stop.
#
#  GOOD TO KNOW
#    Some pickups only appear after something has happened in the story.
#    They aren't counted as left until they're really there. Corpses are
#    gone while your SEN is 0, so those wait too.
#
#    The Chaos Dungeon's floors are different every time. Their chests get
#    arrows and count on the floor you're on, but aren't in the list. Chests
#    there can turn into Mimics when you open them. Then the arrow is red.
#
#    It reads the game's own records, so things you picked up before
#    installing it are already ticked off. It never changes anything.
#
#  CONTROLS (in the list)
#    Up/Down scroll    Enter lead me there    Shift hide/show cleared zones
#    Esc close
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module ChestFinder
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  OPEN_KEY     = 0x75   # opens the zone list (Windows key code); 0x75 = F6
  SHOW_MARKS   = true   # arrows over chests and pickups
  SHOW_COUNTER = true   # the "Items left" counter
  SHOW_NEAREST = true   # the counter also says how far the nearest one is

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # Every chest and pickup in the game: map => [pickup events, chest events].
  # Corpses count as pickups. A few dead dogs the game never lets you search
  # are left out.
  EVENTS = {
    1   => [[9], []],
    2   => [[26, 27, 28, 29, 31, 33, 34, 35, 36, 42, 44, 81, 89], []],
    3   => [[25, 26, 27, 28, 29, 39], []],
    4   => [[57, 58, 59, 61, 62], []],
    5   => [[13, 14, 15, 28, 33, 41, 43, 45, 84, 115, 120, 135, 136, 141, 151, 154, 155, 157, 158], [11]],
    6   => [[35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50], []],
    8   => [[35, 42, 45, 47, 50, 51, 54, 55, 56, 57, 59], []],
    9   => [[32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42], []],
    10  => [[40, 41, 42, 43], []],
    11  => [[38, 39, 40, 41, 42, 43, 94], [7, 44]],
    13  => [[11, 12], []],
    14  => [[9, 10, 12, 13, 14, 15, 16, 24, 26, 27], []],
    15  => [[17, 18, 19, 20, 21, 22], []],
    16  => [[3, 4], []],
    18  => [[6, 7, 8], []],
    20  => [[6, 7], []],
    24  => [[20, 21, 22], []],
    25  => [[23, 24, 25, 26, 27, 28], [22]],
    26  => [[18, 19, 20, 21, 22, 23, 24, 25, 26, 35], []],
    27  => [[5, 6, 7, 21], []],
    28  => [[80, 81, 82, 83, 84], []],
    30  => [[20], [19]],
    31  => [[60, 61, 63, 64, 65, 66, 67, 68, 74, 75, 76, 77, 79, 94, 95], [62]],
    32  => [[11, 12, 13, 18], []],
    33  => [[24, 95, 96, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113], []],
    34  => [[84, 191, 192, 193, 194, 195, 196, 198], [72]],
    35  => [[3, 11, 12, 13, 14, 15, 16, 17, 19, 20, 21, 23, 24, 25, 26, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39], [18, 75]],
    36  => [[9, 10, 13], []],
    37  => [[55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 82], [30]],
    38  => [[42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 58, 72, 73], []],
    39  => [[122, 124, 126, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 144, 145, 146], []],
    40  => [[13, 14, 15, 16, 17, 18, 19, 21, 22, 23, 24, 25, 26, 27], []],
    41  => [[12, 13, 14, 62, 72], []],
    42  => [[61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 87, 88], [80]],
    44  => [[7, 8, 9, 11], []],
    45  => [[14, 15, 16, 17, 18, 19, 29, 32, 33, 34, 35, 39], []],
    47  => [[12, 13, 14, 15, 16], []],
    51  => [[43, 44, 49, 54, 61, 62, 63, 64, 65], []],
    52  => [[19, 21, 27], []],
    53  => [[11, 22, 23, 24, 25, 26, 27, 28, 29, 57, 59, 60], []],
    54  => [[4], []],
    56  => [[28, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98], []],
    57  => [[48, 49, 50, 51, 52, 53, 54, 55, 56], [57, 58]],
    59  => [[5], [10]],
    61  => [[30, 91, 94, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110], []],
    63  => [[26, 27, 28, 29, 30, 31, 32, 33, 40, 42], []],
    65  => [[5, 56, 57, 58, 59, 63], []],
    66  => [[39, 40, 41, 42], [14]],
    67  => [[16, 17, 65, 70, 71, 72, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 89, 98, 99], [73, 87, 88]],
    69  => [[55], []],
    70  => [[8], [4]],
    71  => [[19, 25, 26, 27, 28, 29, 30, 31, 32, 33, 35, 46], [48]],
    72  => [[6], []],
    75  => [[22, 23, 24], []],
    76  => [[70, 71, 72, 74, 75, 76, 77, 78, 81, 82], []],
    77  => [[23], []],
    78  => [[76, 77, 78, 82], []],
    79  => [[11, 12, 13], []],
    80  => [[7, 8, 9, 10, 11, 12, 13, 23], []],
    81  => [[9], []],
    82  => [[10, 11, 12, 13], [14]],
    83  => [[35, 36, 37, 38, 39, 40, 41], []],
    84  => [[14, 15, 16, 17, 18, 19, 20, 22, 23, 24, 25], [21]],
    86  => [[56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 90, 91, 92], []],
    91  => [[9, 10, 11, 12, 13, 14, 15, 16], []],
    92  => [[11, 13], []],
    93  => [[22, 23, 25, 26], [28]],
    94  => [[4, 5, 6], []],
    95  => [[18, 19, 20, 21, 22, 23, 24, 27], []],
    96  => [[14, 15], []],
    101 => [[8], []],
    102 => [[35, 36, 37, 38, 39, 41, 42, 43], []],
    103 => [[42], []],
    104 => [[6], []],
    105 => [[23, 24], []],
    106 => [[11], []],
    107 => [[11, 23], []],
    108 => [[31], []],
    111 => [[3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], []],
    112 => [[6, 7, 14], []],
    114 => [[2, 14, 15, 16, 17, 18], []],
    115 => [[5, 6], []],
    116 => [[9, 10, 11, 12, 15], [14]],
    117 => [[65, 66, 67], []],
    118 => [[80, 81, 82, 83, 86], [84]],
    120 => [[55, 56, 57, 58, 59, 60, 61, 65], []],
    122 => [[41, 42, 44, 45], []],
    123 => [[57, 58, 59, 60], []],
    124 => [[74, 75, 76, 77, 78, 79, 81, 82], [80]],
    126 => [[25, 26, 27, 29, 30, 31, 32, 33, 35, 36, 37, 38, 39, 40, 41], [34]],
    127 => [[10, 11, 12], []],
    128 => [[7, 8], []],
    129 => [[8, 9, 10, 11, 12, 13, 14], []],
    130 => [[], [76]],
    131 => [[10, 11, 12, 13], []],
    134 => [[22, 23, 24, 26], [25]],
    135 => [[34], []],
    136 => [[3, 9], []],
    138 => [[7], [5, 6]],
    139 => [[9, 11, 12, 23, 39, 40, 41, 42, 43, 44, 45, 46, 47, 50, 51, 52, 53, 54, 55, 56, 57, 70], []],
    141 => [[5, 6], []],
    142 => [[36], []],
    143 => [[45], []],
    144 => [[8, 17, 18, 19, 20, 22], []],
    145 => [[20, 21, 22], [19]],
    147 => [[62, 63, 64, 69, 70, 71, 72, 73, 74, 75], []],
    148 => [[26, 27, 28, 29, 30, 31, 32, 33, 34], [64]],
    149 => [[12, 13, 14], []],
    150 => [[], [8]],
    151 => [[13, 14, 15, 16, 17, 18, 19, 20, 41], []],
    152 => [[69, 70, 82], []],
    153 => [[24, 25], [23]],
    154 => [[10], []],
    155 => [[45, 46, 47, 48, 50, 51, 52, 53, 54, 55, 56, 58, 59, 60, 61, 62, 63, 64, 65, 76], [49, 57]],
    156 => [[30, 31], []],
    157 => [[59, 60, 61, 62, 63], []],
    158 => [[27], [7]],
    159 => [[7, 8], [9]],
    161 => [[3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 45, 49, 50, 52, 57, 58, 59, 60, 61, 62, 67, 68, 69, 70, 83, 95, 96, 112, 113, 114, 119, 131, 132, 138], [71]],
    162 => [[7], []],
    163 => [[7, 8], []],
    164 => [[4], []],
    165 => [[32, 33, 34], [31]],
    166 => [[60], [59]],
    167 => [[75], []],
    168 => [[21], []],
    169 => [[9], []],
    170 => [[28, 29, 30], []],
    173 => [[13, 14], []],
    174 => [[], [4]],
    176 => [[2], []],
    177 => [[], [14]],
    182 => [[], [2]],
    198 => [[6, 7], []],
    215 => [[5], []],
    252 => [[14, 18], []],
    260 => [[8, 15, 16, 17, 18, 19], []],
    261 => [[2, 6, 9], []],
    275 => [[19], []],
    310 => [[11, 27, 30, 31, 32, 33, 34], []],
    311 => [[], [4]],
    312 => [[77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88], []],
    316 => [[21, 22, 23, 24, 25, 26, 27, 28, 29, 39], []],
    318 => [[30, 32, 33, 34, 35, 36, 37, 38, 39, 42], []],
    319 => [[26, 27, 28, 29, 30, 31, 32], [33]],
    320 => [[126, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 144, 145, 146, 147, 148, 149, 151], [150, 152]],
    321 => [[57, 60, 62, 63, 64, 65, 66], []],
    322 => [[24], []],
    323 => [[19, 20, 21], []],
    324 => [[4, 5, 10, 11, 12, 13, 14, 15, 16, 17], []],
    327 => [[2], []],
    328 => [[60, 61, 62, 63], []],
    331 => [[24, 25, 26], []],
    332 => [[23, 24], []],
    333 => [[92, 93, 94, 97, 98, 99, 100, 101, 102, 103, 105, 106, 107, 109], [108]],
    334 => [[32, 33, 34, 35, 36, 38], []],
    335 => [[19, 20, 21, 22], [18]],
    336 => [[93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115], [121, 122, 123, 124, 125, 126]],
    338 => [[11, 12, 13, 14, 15, 16, 17], [10]],
    340 => [[36, 37, 38, 39, 40, 41, 42, 43, 44, 46, 47], [45, 82]],
    342 => [[23, 24], []],
    343 => [[28, 29, 30, 31], []],
    345 => [[16, 17, 18, 19, 20, 21, 22, 26], []],
    346 => [[15], []],
    347 => [[31, 37, 38, 39, 50, 60, 61, 62, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 88, 101], [36, 40]],
    348 => [[16, 17], []],
    349 => [[31, 32, 33, 34, 39, 41, 42, 45, 55], [44, 54]],
    350 => [[11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23], []],
    351 => [[12, 15], []],
    353 => [[], [7, 8, 79, 112]],
    354 => [[5, 6, 7, 8, 9, 10, 11, 12, 13], []],
    355 => [[9, 10, 11, 12, 13, 14, 15, 16], []],
    357 => [[24], []],
    361 => [[3, 16], []],
    376 => [[7, 8, 9, 10, 11], []],
    377 => [[5, 6, 7, 8, 9], []],
    409 => [[41], []],
    410 => [[35, 41, 43, 56, 57, 58], [5]],
  }

  # The pickups that are corpses: gone while your SEN is 0, and for good once
  # you've eaten them.
  CORPSES = {
    2   => [31, 33, 34, 35, 36, 42],
    3   => [27, 29],
    5   => [13, 14, 136],
    6   => [37],
    8   => [59],
    25  => [26],
    30  => [20],
    31  => [76, 77],
    33  => [95, 96],
    34  => [191],
    35  => [28],
    36  => [13],
    37  => [82],
    38  => [43, 58],
    41  => [14],
    45  => [17, 18, 19],
    51  => [43, 44, 49, 54],
    52  => [19, 21],
    65  => [5],
    66  => [41],
    67  => [16, 17, 65, 86, 89],
    69  => [55],
    72  => [6],
    86  => [79],
    93  => [22, 25, 26],
    95  => [27],
    102 => [43],
    114 => [2],
    127 => [12],
    129 => [13, 14],
    131 => [13],
    142 => [36],
    147 => [75],
    151 => [41],
    159 => [7],
    161 => [9, 132, 138],
    321 => [57],
    322 => [24],
    333 => [92, 93, 94],
  }

  # Which ones you can't walk to, by the spot you come onto their map at. For
  # the Route Finder. The rest can be walked to from anywhere on their map.
  NO_WAY = {
    [51, 17, 7] => [43, 44, 49, 54, 61, 62, 63, 64, 65],
    [51, 16, 15] => [43, 44, 49, 54, 61, 62, 63, 64, 65],
    [51, 18, 12] => [43, 44, 49, 54, 61, 62, 63, 64, 65],
    [56, 24, 108] => [28, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 98],
    [56, 24, 16] => [28, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 98, 95, 96, 97],
    [56, 39, 61] => [95, 96, 97],
    [56, 23, 1] => [95, 96, 97],
    [2, 58, 63] => [26, 27, 28, 31, 33, 34, 35, 36, 42],
    [2, 31, 63] => [29, 44, 81, 89],
    [2, 70, 26] => [29, 44, 81, 89],
    [2, 24, 57] => [29, 44, 81, 89],
    [9, 49, 83] => [35, 36, 37, 38, 39, 40, 41, 42],
    [9, 19, 88] => [35, 36, 37, 38, 39, 40, 41, 42],
    [9, 6, 83] => [35, 36, 37, 38, 39, 40, 41, 42],
    [9, 19, 78] => [32, 33, 34],
    [9, 44, 63] => [32, 33, 34],
    [9, 18, 66] => [32, 33, 34],
    [155, 99, 16] => [45, 46, 47, 48, 50, 51, 52, 53, 54, 55, 56, 58, 59, 49, 57],
    [155, 40, 36] => [60, 61, 62, 63, 64, 65, 76],
    [155, 30, 5] => [60, 61, 62, 63, 64, 65, 76],
    [155, 54, 9] => [60, 61, 62, 63, 64, 65, 76],
    [155, 60, 23] => [60, 61, 62, 63, 64, 65, 76],
    [11, 6, 42] => [38, 41, 42, 43, 7],
    [11, 1, 44] => [38, 41, 42, 43, 7],
    [11, 11, 9] => [38, 41, 42, 43, 7],
    [11, 61, 40] => [39, 40, 94, 44],
    [11, 51, 31] => [39, 40, 94, 44],
    [11, 31, 9] => [39, 40, 94, 44],
    [11, 58, 41] => [39, 40, 94, 44],
    [66, 26, 10] => [39, 40],
    [66, 21, 43] => [41, 42, 14],
    [66, 43, 18] => [41, 42, 14],
    [66, 51, 18] => [41, 42, 14],
    [66, 40, 34] => [41, 42, 14],
    [66, 57, 6] => [41, 42, 14],
    [66, 21, 21] => [41, 42, 14],
    [69, 41, 41] => [55],
    [69, 21, 7] => [55],
    [69, 32, 17] => [55],
    [69, 35, 5] => [55],
    [69, 5, 18] => [55],
    [69, 10, 44] => [55],
    [69, 30, 44] => [55],
    [14, 36, 8] => [9, 10, 13, 15, 16, 24, 27],
    [14, 66, 29] => [9, 10, 13, 12, 14, 26],
    [14, 40, 28] => [9, 10, 13, 15, 16, 24, 27],
    [14, 61, 8] => [9, 10, 13, 12, 14, 26],
    [14, 14, 29] => [12, 14, 26, 15, 16, 24, 27],
    [14, 10, 8] => [12, 14, 26, 15, 16, 24, 27],
    [77, 7, 6] => [23],
    [77, 18, 20] => [23],
    [77, 18, 5] => [23],
    [77, 7, 3] => [23],
    [67, 126, 17] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 30, 18] => [80, 81, 86, 99, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 11, 23] => [80, 81, 86, 99, 74, 75, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 53, 23] => [80, 81, 86, 99, 74, 75, 65, 70, 83, 84, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 29, 23] => [80, 81, 86, 99, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 1, 14] => [80, 81, 86, 99, 74, 75, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 212, 1] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 182, 23] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 76, 15] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 85, 87, 88, 76, 77, 78, 79],
    [67, 200, 1] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 87, 88, 76, 77, 78, 79],
    [67, 147, 1] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 76, 77, 78, 79],
    [67, 102, 10] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88],
    [67, 102, 23] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88],
    [67, 77, 23] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 85, 87, 88, 76, 77, 78, 79],
    [67, 166, 23] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 125, 23] => [80, 81, 86, 99, 74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [67, 148, 23] => [74, 75, 65, 70, 16, 17, 71, 72, 83, 84, 82, 89, 98, 73, 85, 87, 88, 76, 77, 78, 79],
    [86, 58, 13] => [56, 57],
    [86, 68, 45] => [56, 57],
    [86, 60, 73] => [56, 57],
    [86, 1, 18] => [58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 90, 91, 92],
    [86, 30, 13] => [58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 90, 91, 92],
    [95, 42, 11] => [18, 19, 20, 21, 22, 23, 24],
    [95, 4, 1] => [27],
    [95, 10, 10] => [27],
    [95, 27, 18] => [27],
    [95, 36, 25] => [27],
    [95, 9, 13] => [27],
    [34, 27, 68] => [72],
    [34, 27, 17] => [72],
    [34, 7, 9] => [72],
    [34, 27, 28] => [72],
    [34, 48, 10] => [72],
    [37, 0, 13] => [55, 56, 57, 58, 59, 60, 61, 82, 62, 63, 64, 65, 66, 67, 69, 70, 71, 72, 73, 74],
    [37, 6, 2] => [55, 56, 57, 58, 59, 60, 61, 82, 68, 30, 62, 63, 64, 65, 66, 67, 69, 70, 71, 72, 73, 74],
    [37, 63, 56] => [68, 30, 62, 63, 64, 65, 66, 67, 69, 70, 71, 72, 73, 74],
    [37, 63, 13] => [68, 30],
    [37, 30, 5] => [68, 30],
    [37, 12, 38] => [68, 30, 62, 63, 64, 65, 66, 67, 69, 70, 71, 72, 73, 74],
    [37, 63, 16] => [68, 30],
    [37, 4, 63] => [68, 30],
    [37, 45, 46] => [68, 30, 62, 63, 64, 65, 66, 67, 69, 70, 71, 72, 73, 74],
    [37, 22, 16] => [68, 30],
    [36, 20, 9] => [9, 10],
    [36, 11, 33] => [13],
    [36, 11, 15] => [13],
    [36, 11, 25] => [13],
    [75, 21, 15] => [22, 23],
    [75, 11, 23] => [22, 23],
    [75, 11, 12] => [22, 23],
    [75, 16, 68] => [24],
    [75, 21, 33] => [24],
    [75, 11, 33] => [24],
    [82, 38, 14] => [10, 11, 12, 13],
    [82, 38, 32] => [14],
    [82, 12, 1] => [14],
    [82, 3, 26] => [14],
    [53, 51, 25] => [11, 22, 23, 24, 25, 26, 27, 28, 29, 59, 60],
    [53, 24, 21] => [11, 22, 23, 24, 25, 26, 27, 28, 29, 59, 60, 57],
    [53, 48, 24] => [11, 22, 23, 24, 25, 26, 27, 28, 29, 59, 60],
    [53, 23, 78] => [57],
    [53, 23, 38] => [57],
    [53, 15, 38] => [57],
    [53, 8, 25] => [57],
    [53, 50, 52] => [57],
    [44, 1, 3] => [7, 8, 9],
    [44, 24, 3] => [11],
    [44, 11, 23] => [11],
    [78, 23, 8] => [77, 82],
    [78, 6, 8] => [77, 82],
    [78, 5, 33] => [76, 78],
    [78, 23, 28] => [76, 78],
    [96, 42, 38] => [14],
    [96, 1, 16] => [15],
    [112, 26, 18] => [6, 7, 14],
    [118, 1, 29] => [80, 81, 82, 83, 86],
    [118, 1, 4] => [80, 81, 82, 83, 84],
    [118, 5, 1] => [80, 81, 82, 83, 84],
    [118, 33, 9] => [84, 86],
    [118, 17, 5] => [84, 86],
    [118, 1, 9] => [84, 86],
    [118, 1, 14] => [84, 86],
    [118, 1, 19] => [84, 86],
    [182, 15, 10] => [2],
    [182, 15, 9] => [2],
    [158, 32, 38] => [7],
    [158, 9, 43] => [7],
    [158, 21, 39] => [7],
    [167, 17, 38] => [75],
    [316, 27, 9] => [23],
    [316, 33, 9] => [23],
    [316, 47, 9] => [23],
    [316, 8, 18] => [21, 24, 25, 26, 28, 29],
    [316, 8, 6] => [21, 24, 25, 26, 28, 29],
    [319, 36, 9] => [26],
    [319, 62, 9] => [26],
    [319, 49, 9] => [26],
    [319, 10, 20] => [27, 28, 29, 30, 31, 32, 33],
    [319, 11, 5] => [27, 28, 29, 30, 31, 32, 33],
    [318, 10, 18] => [30, 32, 33, 36, 42],
    [318, 50, 18] => [34, 35, 37, 38, 39],
    [321, 12, 19] => [60, 62, 63, 64, 65, 66],
    [321, 25, 10] => [57],
    [321, 51, 10] => [57],
    [321, 66, 10] => [57],
    [321, 30, 10] => [57],
    [320, 43, 38] => [133, 134, 135, 136, 137, 142, 151],
    [320, 11, 38] => [126, 138, 139, 140, 141, 143, 144, 145, 146, 147, 148, 149, 150, 152],
    [410, 33, 14] => [35, 41, 43, 5],
    [410, 33, 62] => [35, 41, 43, 5],
    [410, 30, 98] => [56, 57, 58],
    [410, 4, 21] => [56, 57, 58],
  }

  # The ones that depend on the story: their event pages in order, as
  # [conditions, what the page is]. The last page whose conditions hold counts.
  SPECIAL = {
    [1, 9] => [[[[:sw, 27]], :left], [[[:self, "A"]], :done], [[[:sw, 515]], :none]],
    [2, 81] => [[[[:sw, 14]], :left], [[[:self, "A"]], :done]],
    [8, 35] => [[[[:sw, 185]], :left], [[[:sw, 185], [:self, "A"]], :done], [[[:self, "B"]], :none], [[[:sw, 183]], :none], [[[:sw, 642]], :none]],
    [27, 21] => [[[[:sw, 599]], :left], [[[:self, "A"]], :done], [[[:sw, 482]], :none], [[[:sw, 417]], :none], [[[:sw, 418]], :none], [[[:sw, 424]], :none], [[[:sw, 425]], :none], [[[:sw, 14]], :later], [[[:sw, 15]], :none]],
    [53, 11] => [[[], :none], [[[:self, "A"]], :none], [[[:var, 97, 2]], :none], [[[:sw, 178]], :none], [[[:var, 97, 7]], :none], [[[:var, 97, 8]], :left], [[[:self, "D"]], :done], [[[:sw, 467]], :none]],
    [54, 4] => [[[], :left], [[[:item, 69]], :done]],
    [65, 63] => [[[[:sw, 473]], :left], [[[:self, "A"]], :done]],
    [66, 39] => [[[[:var, 11, 5]], :left], [[[:self, "A"]], :done], [[[:self, "B"]], :none], [[[:sw, 14]], :later]],
    [80, 23] => [[[[:sw, 215]], :left], [[[:sw, 220]], :left], [[[:self, "A"]], :done], [[[:item, 73]], :done]],
    [93, 28] => [[[[:sw, 78], [:sw, 79]], :left], [[[:self, "A"]], :done]],
    [108, 31] => [[[[:sw, 468]], :left], [[[:self, "A"]], :done], [[[:sw, 467]], :none]],
    [136, 3] => [[[], :left], [[[:item, 70]], :done]],
    [157, 63] => [[[], :left], [[[:self, "A"]], :done], [[[:sw, 14]], :later], [[[:self, "B"]], :none]],
    [158, 27] => [[[[:var, 89, 4]], :left], [[[:self, "A"]], :done]],
    [320, 126] => [[[[:sw, 896]], :left], [[[:self, "A"]], :done]],
    [334, 38] => [[[[:var, 889, 6]], :left], [[[:self, "A"]], :done]],
    [347, 38] => [[[], :left], [[[:sw, 1065]], :done]],
    [347, 39] => [[[], :left], [[[:sw, 1070]], :done]],
    [347, 40] => [[[], :left], [[[:sw, 1066]], :done]],
    [347, 50] => [[[], :left], [[[:sw, 1069]], :done]],
    [347, 60] => [[[], :left], [[[:sw, 1071]], :done]],
    [347, 61] => [[[], :left], [[[:sw, 1072]], :done]],
    [347, 62] => [[[], :left], [[[:sw, 1073]], :done]],
    [347, 64] => [[[], :left], [[[:sw, 1074]], :done]],
    [347, 65] => [[[], :left], [[[:sw, 1075]], :done]],
    [347, 101] => [[[], :left], [[[:sw, 1092]], :done]],
    [349, 32] => [[[], :left], [[[:sw, 1076]], :done]],
    [349, 33] => [[[], :left], [[[:sw, 1077]], :done]],
    [349, 34] => [[[], :left], [[[:sw, 1078]], :done]],
    [349, 39] => [[[], :left], [[[:sw, 1081]], :done]],
    [349, 41] => [[[], :left], [[[:sw, 1082]], :done]],
    [349, 42] => [[[], :left], [[[:sw, 1083]], :done]],
    [349, 44] => [[[], :left], [[[:sw, 1085]], :done]],
    [349, 45] => [[[], :left], [[[:sw, 1086]], :done]],
    [349, 54] => [[[], :left], [[[:sw, 1088]], :done]],
    [349, 55] => [[[], :left], [[[:sw, 1087]], :done]],
    [351, 12] => [[[[:sw, 944]], :left], [[[:self, "A"]], :done]],
    [351, 15] => [[[[:sw, 943]], :left], [[[:self, "A"]], :done]],
    [361, 3] => [[[[:sw, 907], [:var, 886, 4]], :none], [[[:self, "A"]], :left], [[[:sw, 906]], :done]],
    [409, 41] => [[[], :left], [[[:self, "A"]], :done], [[[:sw, 1067]], :done]],
    [410, 35] => [[[], :left], [[[:self, "A"]], :done], [[[:sw, 1079]], :done]],
    [410, 41] => [[[], :left], [[[:sw, 1082]], :done]],
    [410, 43] => [[[], :left], [[[:sw, 1084]], :done]],
    [410, 56] => [[[], :left], [[[:sw, 1089]], :done]],
    [410, 57] => [[[], :left], [[[:sw, 1090]], :done]],
    [410, 58] => [[[], :left], [[[:sw, 1091]], :done]],
  }

  # [zone, its maps], roughly in the order you reach them. Maps you can only
  # walk through once (the prologue) still get arrows, but aren't listed.
  ZONES = [
    ["Rabbit Hole",                  [1, 51, 53]],
    ["Beheading Information Desk",   [52]],
    ["Hall",                         [54, 136, 150]],
    ["Library Dream",                [101]],
    ["Lutwidge Town",                [2, 5]],
    ["Charles Tavern",               [166]],
    ["Sewer",                        [56]],
    ["Underbridge",                  [131]],
    ["Brothel Street",               [3, 4, 59]],
    ["Tenniel Bridge",               [130]],
    ["Liddell Cemetery",             [33]],
    ["Ripon Grand Cathedral",        [34]],
    ["Crypt",                        [61]],
    ["Pond of Bloody Tears",         [37, 65]],
    ["Torture Chambers",             [16, 63]],
    ["Park of Fog",                  [6]],
    ["Mental Ward",                  [66, 67, 69, 176]],
    ["Witch's House",                [20, 70]],
    ["Spore Forest",                 [38, 71, 72]],
    ["Ruined House",                 [18]],
    ["Duchess' Mansion",             [41, 75, 76, 77, 78, 79]],
    ["Dinner Party",                 [80]],
    ["Billingsgate Fish Market",     [25, 86, 91, 92, 93, 94]],
    ["Slaughterhouse",               [30, 95, 96, 102, 103, 105, 106]],
    ["Carroll River",                [31, 107, 108]],
    ["Old Sheep's Shop",             [32, 111]],
    ["Beach of Grief",               [26]],
    ["Corpse-Eating Demon's Den",    [252]],
    ["Sea Turtle Restaurant",        [27]],
    ["Oysters' Rotted Sea",          [28, 117, 118, 120, 122, 123, 124]],
    ["Garden of the Heart",          [35, 104]],
    ["Red Castle Frissel",           [36, 135, 143, 145, 148]],
    ["Croquet Grounds",              [134]],
    ["Treasury",                     [138]],
    ["Atrium",                       [142]],
    ["The Court",                    [144]],
    ["Execution Site",               [147]],
    ["Upper Lutwidge Town",          [8, 153]],
    ["Ruined Brothel",               [151]],
    ["Ox Ward University",           [9, 149, 154, 155]],
    ["Elevator",                     [10, 129]],
    ["Endless Tea Party",            [156]],
    ["Sick Clock Tower",             [24, 157, 158, 159]],
    ["Mushroom Village",             [39]],
    ["Backyard",                     [40]],
    ["Basement",                     [81, 261]],
    ["Gullet",                       [82]],
    ["Stomach",                      [42]],
    ["Intestines",                   [84]],
    ["Foodproductive Organs",        [83]],
    ["Pumpkin Base",                 [115, 116]],
    ["Fuming Forest",                [47, 126, 127, 128, 182, 311]],
    ["Ship Graveyard",               [11, 13]],
    ["HMS Erebus",                   [14, 15]],
    ["Passenger Ship Atlantica",     [114]],
    ["The Terrible Tragic Hotel",    [112]],
    ["Deep Sea",                     [139, 141]],
    ["Abandoned Station Hanover",    [45]],
    ["Queensland-Bound",             [163]],
    ["Cliff of Night-gaunts",        [164]],
    ["Nameless Forest",              [44, 161, 162]],
    ["Queensland",                   [57, 177, 260, 275]],
    ["Queen's Castle",               [165, 167, 168, 169, 170]],
    ["Circus Tent",                  [173, 174]],
    ["Dungeon",                      [152, 198, 215]],
    ["Crimean Nursing Graveyard",    [310, 312, 316, 318, 319, 320, 321, 322, 323, 324, 327, 328]],
    ["Deserted Snowy Road",          [331]],
    ["White Beach",                  [332]],
    ["Avalanche Woods",              [333]],
    ["Unicorn's Forest",             [334]],
    ["Lion's Fort",                  [335]],
    ["Snowfield",                    [336]],
    ["Mountains of Madness",         [338, 340]],
    ["Suspension Bridge",            [342]],
    ["Windless Valley",              [343]],
    ["White Castletown",             [345, 346, 347, 349, 357, 409, 410]],
    ["Remote Jail",                  [348]],
    ["White Garden",                 [350]],
    ["Dueling Grounds",              [351]],
    ["Winterbell",                   [353, 354, 355, 361, 376, 377]],
  ]

  # Settings come from the Mod Menu when it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  #--------------------------------------------------------------------------
  # * What's left
  #--------------------------------------------------------------------------
  def self.met?(map_id, event_id, cond)
    case cond[0]
    when :sw   then $game_switches[cond[1]]
    when :var  then $game_variables[cond[1]] >= cond[2]
    when :self then $game_self_switches[[map_id, event_id, cond[1]]]
    when :item then $game_party.has_item?($data_items[cond[1]])
    end
  end

  # :left   there to take right now
  # :done   taken
  # :later  not there yet
  # :gone   the story has removed it
  CORPSE_PAGES = [[[], :left], [[[:self, "A"]], :done], [[[:self, "B"]], :none], [[[:sw, 14]], :later]]

  # Under water for good once the Beach of Grief is flooded: the old beach,
  # and what you could only get to from there.
  FLOOD, FLOODED = 574, [26, 27, 252]

  def self.state(map_id, event_id)
    now = state_there(map_id, event_id)
    now != :done && $game_switches[FLOOD] && FLOODED.include?(map_id) ? :gone : now
  end

  def self.state_there(map_id, event_id)
    return dungeon_state(event_id) if dungeon?(map_id)
    pages = SPECIAL[[map_id, event_id]] || (CORPSES[map_id] && CORPSES[map_id].include?(event_id) ? CORPSE_PAGES : nil)
    return $game_self_switches[[map_id, event_id, "A"]] ? :done : :left unless pages
    i = (0...pages.size).to_a.reverse.find { |n| pages[n][0].all? { |c| met?(map_id, event_id, c) } }
    return :done if $game_self_switches[[map_id, event_id, "A"]] && pages.any? { |c, s| s == :done && c.include?([:self, "A"]) }
    return pages[i][1] if i && pages[i][1] != :none
    last = (0...pages.size).select { |n| pages[n][1] == :left }.last
    i.nil? || i < last ? :later : :gone
  end

  def self.chest?(map_id, event_id); dungeon?(map_id) || EVENTS[map_id][1].include?(event_id); end
  def self.all_on(map_id)
    return dungeon_chests.keys if dungeon?(map_id)
    EVENTS[map_id] ? EVENTS[map_id][0] + EVENTS[map_id][1] : []
  end
  def self.left_on(map_id); all_on(map_id).select { |e| state(map_id, e) == :left }; end

  #--------------------------------------------------------------------------
  # * The Chaos Dungeon: up to six chests on a floor, each with a switch for
  #   being there, being a Mimic (big or small) and being done
  #--------------------------------------------------------------------------
  CHEST_THERE, CHEST_MIMIC, CHEST_SMALL_MIMIC, CHEST_DONE = 665, 846, 853, 781

  # Only for the floor you're on.
  def self.dungeon?(map_id)
    !EVENTS[map_id] && map_id == $game_map.map_id && !dungeon_chests.empty?
  end

  # event => which of the six
  def self.dungeon_chests
    return @dungeon_chests if @dungeon_map == $game_map.map_id
    @dungeon_map = $game_map.map_id
    @dungeon_chests = {}
    $game_map.events.each do |id, ev|
      c = ev.instance_variable_get(:@event).pages[0].condition
      n = c.switch1_id - CHEST_THERE
      @dungeon_chests[id] = n if c.switch1_valid && n.between?(0, 5)
    end
    @dungeon_chests
  end

  def self.dungeon_state(event_id)
    n = dungeon_chests[event_id]
    return :done if $game_switches[CHEST_DONE + n]
    mimic?($game_map.map_id, event_id) || $game_switches[CHEST_THERE + n] ? :left : :gone
  end

  def self.mimic?(map_id, event_id)
    return false unless dungeon?(map_id) && (n = dungeon_chests[event_id])
    $game_switches[CHEST_MIMIC + n] || $game_switches[CHEST_SMALL_MIMIC + n]
  end

  # White Castletown's rooftops are maps of their own. A pickup you can get to
  # from both only counts once.
  ROOFS = [409, 410]
  def self.shared?(map_id, event_id); ROOFS.include?(map_id) && SPECIAL.include?([map_id, event_id]); end

  # [name, left, total, chests left, still to come, are you there?] per zone.
  # What the story has removed isn't part of the total.
  Zone = Struct.new(:name, :left, :total, :chests, :later, :here)
  def self.zones
    ZONES.map do |name, maps|
      z = Zone.new(name, 0, 0, 0, 0, maps.include?($game_map.map_id))
      maps.each do |m|
        all_on(m).each do |e|
          s = state(m, e)
          next if s == :gone || shared?(m, e)
          z.total += 1
          z.later += 1 if s == :later
          next unless s == :left
          z.left += 1
          z.chests += 1 if chest?(m, e)
        end
      end
      z
    end
  end

  #--------------------------------------------------------------------------
  # * The nearest one you're missing, for the Route Finder mod
  #--------------------------------------------------------------------------
  def self.guides?; defined?(RouteFinder) && RouteFinder.respond_to?(:leads_to_item?); end

  # Can it be walked to from the spot you came onto its map at?
  def self.no_way?(spot, event_id)
    l = NO_WAY[spot]
    !l.nil? && l.include?(event_id)
  end

  # A Route Finder target, or nil if there's no open way to any.
  def self.nearest(maps = nil)
    maps ||= ZONES.map { |_, l| l }.flatten
    left = {}
    maps.each { |m| l = left_on(m); left[m] = l unless l.empty? }
    nearest_of(left)
  end

  def self.nearest_of(left)
    return nil if left.empty?
    map  = $game_map.map_id
    from = RouteFinder.origin
    from = nil unless from && from[0] == map
    here = (left[map] || []).reject { |e| from && no_way?(from, e) }
    return closest(map, here, [$game_player.x, $game_player.y]) unless here.empty?
    t    = [:items, left]
    path = RouteFinder.search(RouteFinder.from_here, t, true)
    spot = path ? RouteFinder.leads_to(path.last) : RouteFinder.bonfire_spot(t)
    spot && closest(spot[0], left[spot[0]].reject { |e| no_way?(spot, e) }, spot[1, 2])
  end

  def self.closest(map, list, from)
    events = map == $game_map.map_id ? $game_map.events : load_data(sprintf("Data/Map%03d.rvdata2", map)).events
    e = list.min_by { |id| (events[id].x - from[0]).abs + (events[id].y - from[1]).abs }
    [:item, map, e, events[e].x, events[e].y]
  end

  #--------------------------------------------------------------------------
  # * Hotkey (only while the game window is focused)
  #--------------------------------------------------------------------------
  GetAsyncKeyState    = Win32API.new('user32', 'GetAsyncKeyState', 'i', 'i')
  GetForegroundWindow = Win32API.new('user32', 'GetForegroundWindow', '', 'i')
  GAME_HWND = Win32API.new('user32', 'FindWindowA', 'pp', 'i').call('RGSS Player', 0)

  def self.poll_key
    down = (GetAsyncKeyState.call(OPEN_KEY) & 0x8000) != 0
    down &&= (GetAsyncKeyState.call(0x10) & 0x8000) == 0   # not with Shift
    down &&= (GAME_HWND == 0 || GetForegroundWindow.call == GAME_HWND)
    @requested = true if down && !@was_down && SceneManager.scene.is_a?(Scene_Map)   # only on the map, so a press elsewhere isn't saved up for later
    @was_down = down
  end

  def self.requested?;    @requested;         end
  def self.clear_request; @requested = false; end
end

#==============================================================================
# ** ChestMarks - the arrows and the counter on the map
#==============================================================================
class ChestMarks
  COLORS   = { :pickup => [130, 210, 255], :chest => [255, 215, 90], :mimic => [255, 95, 85] }
  Z        = 60    # over the map and its darkness, under message windows
  WIDTH    = 480
  RECHECK  = 15    # frames between looks at what's left
  ALL_DONE = 240   # frames "All found" stays up

  def initialize
    @arrows  = []
    @bitmaps = {}
    @frame   = 0
    @done    = 0
    @left    = []
  end

  def update
    @frame += 1
    if @map_id != $game_map.map_id
      @map_id = $game_map.map_id
      @total  = ChestFinder.all_on(@map_id).size
      @done   = 0
      @near   = nil
      look
      @done = ALL_DONE if @total > 0 && @left.empty?
    elsif @frame % RECHECK == 0
      had = !@left.empty?
      look
      @done = ALL_DONE if had && @left.empty?
    end
    @done -= 1 if @done > 0
    hide = $game_map.interpreter.running? || $game_message.busy?
    update_arrows(hide)
    update_counter(hide)
  end

  def look
    @left = ChestFinder.left_on(@map_id).map { |id| $game_map.events[id] }.compact
  end

  #--------------------------------------------------------------------------
  # * Arrows, only for what's on the screen
  #--------------------------------------------------------------------------
  def update_arrows(hide)
    n = 0
    if !hide && ChestFinder.opt(:SHOW_MARKS)
      bob = [0, 2, 4, 2][(@frame / 8) % 4]
      @left.each do |ev|
        x, y = ev.screen_x, ev.screen_y
        next if x < -16 || x > Graphics.width + 16 || y < 16 || y > Graphics.height + 32
        s = (@arrows[n] ||= new_sprite)
        s.bitmap  = arrow(kind(ev))
        s.x       = x - 9
        s.y       = [y - 46 - bob, 0].max
        s.visible = true
        n += 1
      end
    end
    (n...@arrows.size).each { |i| @arrows[i].visible = false }
  end

  def kind(ev)
    return :pickup unless ChestFinder.chest?(@map_id, ev.id)
    ChestFinder.mimic?(@map_id, ev.id) ? :mimic : :chest
  end

  def new_sprite
    s = Sprite.new
    s.z = Z
    s
  end

  # An 18x12 arrow pointing down, with a dark edge.
  def arrow(kind)
    @bitmaps[kind] ||= begin
      b = Bitmap.new(18, 12)
      dark  = Color.new(0, 0, 0, 220)
      color = Color.new(*COLORS[kind])
      9.times { |i| b.fill_rect(i, i + 1, 18 - i * 2, 2, dark) }
      b.fill_rect(0, 0, 18, 2, dark)
      7.times { |i| b.fill_rect(i + 2, i + 2, 14 - i * 2, 1, color) }
      b
    end
  end

  #--------------------------------------------------------------------------
  # * Counter
  #--------------------------------------------------------------------------
  def update_counter(hide)
    boxed = defined?(DungeonHelper) && DungeonHelper.on? && DungeonHelper.opt(:SHOW_HERE)   # it counts them there
    text = hide || boxed || !ChestFinder.opt(:SHOW_COUNTER) ? "" : counter_text
    return if text.empty? && @counter.nil?
    unless @counter
      @counter = new_sprite
      @counter.bitmap = Bitmap.new(WIDTH, 26)
      @counter.x = Graphics.width - WIDTH - 6
      @counter.y = 6
    end
    @counter.visible = !text.empty?
    return if text == @text || text.empty?
    @text = text
    b = @counter.bitmap
    b.clear
    b.font.size = 20
    w = [b.text_size(text).width + 16, WIDTH].min
    b.fill_rect(WIDTH - w, 0, w, 26, Color.new(0, 0, 0, 150))
    b.font.color = Color.new(255, 255, 255)
    b.draw_text(WIDTH - w + 6, 0, w - 12, 26, text, 1)
  end

  def counter_text
    return @done > 0 ? "All items found here" : "" if @left.empty?
    return "Items left: #{@left.size}" unless ChestFinder.opt(:SHOW_NEAREST)
    # Only worked out again when you've moved or it's time for another look.
    if @from_x != $game_player.x || @from_y != $game_player.y || @frame % RECHECK == 0 || @near.nil?
      @from_x, @from_y = $game_player.x, $game_player.y
      @near = "Items left: #{@left.size}   nearest #{distance}"
    end
    @near
  end

  # Steps from you to the nearest one: "12 right, 3 up".
  def distance
    dx, dy = @left.map { |ev| [wrap(ev.x - $game_player.x, $game_map.width,  $game_map.loop_horizontal?),
                               wrap(ev.y - $game_player.y, $game_map.height, $game_map.loop_vertical?)] }.min_by { |a, b| a.abs + b.abs }
    parts = []
    parts << "#{dx.abs} #{dx > 0 ? 'right' : 'left'}" if dx != 0
    parts << "#{dy.abs} #{dy > 0 ? 'down' : 'up'}"    if dy != 0
    parts.empty? ? "here" : parts.join(", ")
  end

  # On maps that loop around, the short way may lead over the edge.
  def wrap(d, size, loops)
    return d unless loops && d.abs > size / 2
    d > 0 ? d - size : d + size
  end

  def dispose
    (@arrows + [@counter]).compact.each { |s| s.dispose }
    @counter.bitmap.dispose if @counter
    @bitmaps.values.each { |b| b.dispose }
  end
end

#==============================================================================
# ** Window_ChestSummary
#==============================================================================
class Window_ChestSummary < Window_Base
  def initialize
    super(0, 0, Graphics.width, fitting_height(1))
  end

  def set(zones, hiding)
    contents.clear
    total = zones.inject(0) { |s, z| s + z.total }
    left  = zones.inject(0) { |s, z| s + z.left + z.later }
    change_color(normal_color)
    draw_text(0, 0, contents_width, line_height,
              "Found #{total - left} / #{total}    Cleared #{zones.count { |z| z.left == 0 }} / #{zones.size}")
    change_color(system_color)
    draw_text(0, 0, contents_width, line_height, hiding ? "Shift: show cleared" : "Shift: hide cleared", 2)
    change_color(normal_color)
  end
end

#==============================================================================
# ** Window_ChestZones
#==============================================================================
class Window_ChestZones < Window_Selectable
  def initialize(y, height)
    @zones = []
    super(0, y, Graphics.width, height)
  end

  # With the Route Finder, the first row leads you to the nearest one.
  def zones=(list)
    @zones = ChestFinder.guides? ? [nil] + list : list
    self.oy = 0
    create_contents    # as tall as this list
    refresh
    select(@zones[0].nil? ? 0 : list.index { |z| z.here } || 0)
  end

  def item_max; @zones ? @zones.size : 0; end

  def draw_item(index)
    z = @zones[index]
    rect = item_rect_for_text(index)
    if z.nil?
      change_color(Color.new(255, 225, 130))
      draw_text(rect, "Nearest one I'm missing")
      change_color(normal_color)
      return
    end
    change_color(normal_color)
    draw_text(rect.x, rect.y, rect.width - 150, rect.height, z.here ? "#{z.name}  (you're here)" : z.name)
    if z.left == 0
      change_color(Color.new(140, 220, 150))
      draw_text(rect, "Cleared", 2)
    else
      draw_text(rect, "#{z.left} left of #{z.total}", 2)
    end
    change_color(normal_color)
  end

  def update_help
    z = @zones[index]
    if z.nil?
      return @help_window.set_text(ChestFinder.guides? ? "Enter: the Route Finder leads you to it.\nOn a zone: to the nearest one in that zone." : "Every zone is cleared.")
    end
    items = z.left - z.chests
    parts = []
    parts << "#{z.chests} chest#{'s' if z.chests != 1}"  if z.chests > 0
    parts << "#{items} pickup#{'s' if items != 1}" if items > 0
    line = parts.empty? ? "Nothing left here right now." : "Still here: #{parts.join(' and ')}."
    line += "\n#{z.later} more can appear as the story goes on." if z.later > 0
    @help_window.set_text(line)
  end

  # nil on the first row
  def zone; index >= 0 ? @zones[index] : nil; end
end

#==============================================================================
# ** Scene_ChestFinder
#==============================================================================
class Scene_ChestFinder < Scene_MenuBase
  def start
    super
    @summary_window = Window_ChestSummary.new
    @summary_window.viewport = @viewport
    @help_window = Window_Help.new
    @help_window.viewport = @viewport
    @help_window.y = Graphics.height - @help_window.height
    y = @summary_window.height
    @list_window = Window_ChestZones.new(y, @help_window.y - y)
    @list_window.viewport = @viewport
    @list_window.help_window = @help_window
    @list_window.set_handler(:ok,     method(:on_ok)) if ChestFinder.guides?
    @list_window.set_handler(:cancel, method(:return_scene))
    @zones  = ChestFinder.zones
    @hiding = false
    show
    @list_window.activate
  end

  def show
    @summary_window.set(@zones, @hiding)
    @list_window.zones = @hiding ? @zones.reject { |z| z.left == 0 } : @zones
  end

  # Starts the Route Finder. Once more on the one it's leading to: stops it.
  def on_ok
    z = @list_window.zone
    t = ChestFinder.nearest(z && ChestFinder::ZONES.find { |n, _| n == z.name }[1])
    if t && t == RouteFinder.guide
      RouteFinder.guide = nil
      @help_window.set_text("The Route Finder has stopped.")
    elsif t
      RouteFinder.guide = t
      return SceneManager.goto(Scene_Map)
    else
      Sound.play_buzzer
      @help_window.set_text(z && z.left == 0 ? "Nothing left there right now." : "There's no open way to one right now.")
    end
    @list_window.activate
  end

  def update
    super
    return unless Input.trigger?(:A) && !scene_changing?   # :A is Shift
    Sound.play_cursor
    @hiding = !@hiding
    show
  end
end

#==============================================================================
# ** Hooks
#==============================================================================
class << Input
  alias chestfinder_input_update update
  def update
    chestfinder_input_update
    ChestFinder.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias chestfinder_update update
  def update
    chestfinder_update
    chestfinder_check_open
    return if scene_changing?
    @chest_marks ||= ChestMarks.new
    @chest_marks.update
  end

  alias chestfinder_terminate terminate
  def terminate
    chestfinder_terminate
    @chest_marks.dispose if @chest_marks
    @chest_marks = nil
  end

  def chestfinder_check_open
    return unless ChestFinder.requested?
    return ChestFinder.clear_request if scene_changing?
    if $game_map.interpreter.running? || $game_message.busy?
      ChestFinder.clear_request   # not during cutscenes / events
      return
    end
    return if $game_player.moving?     # wait until the step finishes
    ChestFinder.clear_request
    Sound.play_ok
    SceneManager.call(Scene_ChestFinder)
  end
end
