#==============================================================================
# ** Shop Anywhere                            BLACK SOULS II mod (VX Ace)
#==============================================================================
#
#  WHAT IT DOES
#    Press B on the map for a list of the sellers you've met. Pick one to
#    open their shop from wherever you are, with their own goods and prices.
#
#    The last row, "Find an item...", lists everything all of them sell, by
#    name, with who sells it cheapest. Left/Right jump to the next letter,
#    and Enter opens that shop.
#
#  GOOD TO KNOW
#    - A seller is listed once their shop is open to you: some after you've
#      talked to them or made a covenant, the others after you've opened
#      the shop once with this installed.
#    - What they sell goes by the story and your covenant with them, as it
#      does in their own shop.
#    - Sellers who are gone, or won't talk to you at your SEN, are greyed
#      out. Set GONE_TOO to true to keep buying from the ones whose shop you
#      opened with this installed.
#    - Mabel's shops in the Chaos Dungeon aren't listed.
#
#  INSTALL
#    Insert a new slot directly ABOVE "Main" (the very last script), and
#    above "Mod Menu" if you use it. Works on its own; the Mod Menu is
#    optional.
#
#==============================================================================

module ShopAnywhere
  #============================================================================
  # SETTINGS  (the Mod Menu can also change these in-game)
  #============================================================================

  OPEN_KEY = 0x42    # B
  GONE_TOO = false   # true = sellers who died or left still sell

  #============================================================================
  # End of settings. Nothing below needs editing.
  #============================================================================

  # name, where and what, the events that sell: [map, event], and the common
  # event with the shop if it's in one
  Seller = Struct.new(:name, :where, :spots, :common)
  SELLERS = [
    Seller.new("Polar Bear",      "Library Dream: items",            [[101, 5]], 14),
    Seller.new("Node",            "Library Dream: souls",            [[101, 9]]),
    Seller.new("Node's watches",  "Library Dream: covenant",         [[101, 9]], 80),
    Seller.new("Blackwell",       "Lutwidge Town, Ripon: medicine",  [[5, 56], [34, 190]]),
    Seller.new("The doll",        "Mental Ward: medicine",           [[12, 7]]),
    Seller.new("Lizard Bill",     "Serpent God's Altar: sorcery",    [[62, 84]], 81),
    Seller.new("The Duchess",     "Dinner Party: sorcery",           [[80, 14]], 84),
    Seller.new("Queen Lorina",    "Queen's Chamber: cards",          [[137, 7]], 85),
    Seller.new("The Hatter",      "Endless Tea Party: hats",         [[156, 25]], 86),
    Seller.new("Mock Turtle",     "Sea Turtle Restaurant: food",     [[27, 3]], 87),
    Seller.new("Old Sheep",       "Old Sheep's Shop: many things",   [[111, 15]]),
    Seller.new("Hein",            "Station Hanover: black souls",    [[45, 11]]),
    Seller.new("Boots",           "Storage: ore",                    [[94, 7]]),
    Seller.new("Fish seller",     "Billingsgate: fish",              [[86, 21]]),
    Seller.new("Byakhee",         "Charles Tavern: drink",           [[166, 13]]),
    Seller.new("Clown",           "Queensland: candy",               [[57, 27]]),
    Seller.new("Hidden Clown",    "Queensland: hand-mirrors",        [[57, 106]]),
    Seller.new("Dr. Jekyll",      "Nursing Graveyard: medicine",     [[318, 11]]),
  ]

  # Reads a setting: from the Mod Menu if it's installed, else from above.
  def self.opt(name)
    defined?(ModSettings) ? ModSettings.opt(self, name) : const_get(name)
  end

  #--------------------------------------------------------------------------
  # * Goods: [list for the shop, can you only buy?], read from the game
  #--------------------------------------------------------------------------
  # Those of the first shop in a list of commands that you'd get to now.
  #   common: only a shop in this common event, nil: only one that isn't
  #   any:    never mind whether you'd get to it
  def self.goods_in(list, map, event, common, any = false)
    list.each_with_index do |c, i|
      if c.code == 302 && common.nil?
        return shop_at(list, i) if any || open?(list, i, map, event)
      elsif c.code == 117 && c.parameters[0] == common
        inner = (any || open?(list, i, map, event)) && $data_common_events[common].list
        goods = inner && goods_in(inner, map, event, nil, any)
        return goods if goods
      end
    end
    nil
  end

  def self.shop_at(list, at)
    goods = [list[at].parameters]
    goods << list[at].parameters while (at += 1) < list.size && list[at].code == 605
    [goods, goods[0][4]]
  end

  # Would the event get here? Goes outwards through what it's inside of: the
  # conditions have to be true now, and a choice has to be offered.
  def self.open?(list, at, map, event)
    depth = list[at].indent
    (at - 1).downto(0) do |i|
      c = list[i]
      next unless c.indent < depth
      depth = c.indent
      case c.code
      when 111 then return false unless true?(list, i, map, event)
      when 411
        start = (i - 1).downto(0).find { |n| list[n].indent == depth && list[n].code == 111 }
        return false if start.nil? || true?(list, start, map, event)
        # The branch belongs to that condition: go on outside of it.
        return depth == 0 || open?(list, start, map, event)
      when 402
        return false if c.parameters[1] =~ /if\(([^\)]+)\)/i && !Game_Interpreter.new.choice_eval($1)
      end
      return true if depth == 0
    end
    true
  end

  # A condition, answered by the game itself.
  def self.true?(list, i, map, event)
    ask = Game_Interpreter.new
    { :@map_id => map, :@event_id => event, :@list => [list[i], list[-1]], :@index => 0, :@indent => list[i].indent,
      :@params => list[i].parameters, :@branch => {} }.each { |n, v| ask.instance_variable_set(n, v) }
    ask.command_111
    ask.instance_variable_get(:@branch)[list[i].indent] ? true : false
  end

  # The page an event shows now, worked out by the game (and other mods).
  def self.page(map, id)
    data = load_data(sprintf("Data/Map%03d.rvdata2", map)).events[id]
    ev = Game_Event.allocate
    ev.instance_variable_set(:@map_id, map)
    ev.instance_variable_set(:@event, data)
    ev.instance_variable_set(:@id, id)
    [ev.find_proper_page, data.pages]
  end

  # Their goods now, or nil if they don't sell to you (yet, or anymore).
  # Someone whose very first page sells counts once you've been there.
  def self.goods(seller)
    any = nil
    seller.spots.each do |map, id|
      now, pages = page(map, id)
      sold = now && goods_in(now.list, map, id, seller.common)
      return sold if sold && (seller.common || !now.equal?(pages[0]) || starts_with_condition?(now) || visited?(seller))
      any ||= pages.reverse.map { |pg| goods_in(pg.list, map, id, seller.common, true) }.compact.first
    end
    any if opt(:GONE_TOO) && visited?(seller)
  end

  def self.starts_with_condition?(page)
    c = page.condition
    c.switch1_valid || c.variable_valid || c.self_switch_valid
  end

  # [[seller, goods or nil]...], without those you haven't met
  def self.open_shops
    SELLERS.map { |s| [s, goods(s)] }.select { |s, g| g || visited?(s) }
  end

  # Everything the open shops sell: [item, [[price, seller, goods]...]], the
  # cheapest seller first, by name.
  def self.stock
    all = {}
    open_shops.each do |seller, shop|
      next unless shop
      shop[0].each do |kind, id, special, price|
        item = [$data_items, $data_weapons, $data_armors][kind][id]
        next if item.nil? || item.name.empty?
        cost = special == 0 ? item.price : price
        ways = (all[[kind, id]] ||= [item, []])[1]
        ways << [cost, seller, shop] unless ways.any? { |c, s, _| s == seller && c <= cost }
      end
    end
    all.values.each { |_, ways| ways.replace(ways.sort_by.with_index { |w, i| [w[0], i] }) }
    all.values.sort_by { |item, _| item.name.downcase }
  end

  def self.comma(n); n.to_s.reverse.scan(/\d{1,3}/).join(",").reverse; end

  #--------------------------------------------------------------------------
  # * Shops you've been in, kept in your save
  #--------------------------------------------------------------------------
  def self.log
    $game_system.instance_variable_get(:@shopanywhere) || $game_system.instance_variable_set(:@shopanywhere, {})
  end

  def self.visited?(seller); log[seller.name]; end

  def self.visit(list, map, event)
    s = SELLERS.find { |x| x.spots.include?([map, event]) && (x.common ? list.equal?($data_common_events[x.common].list) : !common?(list)) }
    log[s.name] = true if s
  end

  def self.common?(list); SELLERS.any? { |x| x.common && list.equal?($data_common_events[x.common].list) }; end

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
    @requested = true if down && !@was_down && SceneManager.scene.is_a?(Scene_Map)
    @was_down = down
  end

  def self.requested?;    @requested;         end
  def self.clear_request; @requested = false; end
end

class Game_Interpreter
  #--------------------------------------------------------------------------
  # * Shop Processing: remember where you've been
  #--------------------------------------------------------------------------
  alias shopanywhere_command_302 command_302
  def command_302
    ShopAnywhere.visit(@list, @map_id, @event_id) rescue nil
    shopanywhere_command_302
  end
end

#==============================================================================
# ** Screen
#==============================================================================
class Window_ShopList < Window_Selectable
  # The last row finds an item, if there's a shop to look in.
  def initialize(shops)
    @shops = shops
    @find  = shops.any? { |_, goods| goods }
    super(60, 0, 520, fitting_height([[item_max, 1].max, 12].min))
    self.y = (Graphics.height - height) / 2
    refresh
    activate
    select(0) unless shops.empty?
  end

  def item_max; @shops ? @shops.size + (@find ? 1 : 0) : 0; end
  def shop;     @shops[index];                              end
  def find?;    @find && index == @shops.size;              end

  def draw_item(i)
    rect = item_rect_for_text(i)
    if i == @shops.size
      change_color(Color.new(255, 225, 130))
      draw_text(rect, "Find an item...")
      return change_color(normal_color)
    end
    seller, goods = @shops[i]
    change_color(normal_color, !goods.nil?)
    draw_text(rect.x, rect.y, 180, line_height, seller.name)
    draw_text(rect.x + 184, rect.y, rect.width - 184, line_height, goods ? seller.where : "Not selling now", 2)
  end

  def refresh
    super
    return unless @shops.empty?
    change_color(normal_color, false)
    draw_text(4, 0, contents.width - 8, line_height, "You haven't met anyone who sells things yet.")
  end

  def current_item_enabled?; index >= 0 && (find? || !shop[1].nil?); end
  def ok_enabled?;           true;                         end

  def process_ok
    current_item_enabled? ? super : Sound.play_buzzer
  end
end

class Scene_ShopAnywhere < Scene_MenuBase
  LAST = []   # the row you were on, for coming back from a shop

  def start
    super
    @list_window = Window_ShopList.new(ShopAnywhere.open_shops)
    @list_window.select(LAST[0]) if LAST[0] && LAST[0] < @list_window.item_max
    LAST.clear
    @list_window.set_handler(:ok,     method(:on_ok))
    @list_window.set_handler(:cancel, method(:return_scene))
  end

  def on_ok
    LAST[0] = @list_window.index
    return SceneManager.call(Scene_ShopSearch) if @list_window.find?
    goods, only_buy = @list_window.shop[1]
    SceneManager.call(Scene_Shop)
    SceneManager.scene.prepare(goods, only_buy)
  end

  def update
    super
    ShopAnywhere.clear_request
  end
end

#==============================================================================
# ** Finding an item
#==============================================================================
class Window_ShopStock < Window_Selectable
  def initialize(y, height)
    @stock = ShopAnywhere.stock
    super(0, y, Graphics.width, height)
    refresh
    activate
    select(0)
  end

  def item_max; @stock ? @stock.size : 0; end
  def item;     @stock[index][0];         end
  def ways;     @stock[index][1];         end

  def draw_item(i)
    item, ways = @stock[i]
    rect = item_rect_for_text(i)
    draw_icon(item.icon_index, rect.x, rect.y)
    change_color(normal_color, $game_party.gold >= ways[0][0])
    draw_text(rect.x + 28, rect.y, 302, line_height, item.name)
    draw_text(rect.x + 330, rect.y, 90, line_height, ShopAnywhere.comma(ways[0][0]), 2)
    change_color(system_color)
    draw_text(rect.x + 436, rect.y, rect.width - 436, line_height, ways[0][1].name)
    change_color(normal_color)
  end

  def update_help
    @help_window.set_text("") if @stock.empty?
    return if @stock.empty?
    others = ways[1..-1].map { |cost, seller, _| "#{seller.name} #{ShopAnywhere.comma(cost)}" }
    text = "You have #{$game_party.item_number(item)}."
    text += "   Also: #{others.join(', ')}" unless others.empty?
    @help_window.set_text(text + "\nEnter: open this shop   Left/Right: next letter")
  end

  # To the first item with another letter.
  def cursor_right(wrap = false); letter(1);  end
  def cursor_left(wrap = false);  letter(-1); end

  def current_item_enabled?; !@stock.empty?; end

  def letter(by)
    return if @stock.empty?
    firsts = (0...item_max).select { |i| i == 0 || first(i) != first(i - 1) }
    at = firsts.rindex { |i| i <= index }
    select(firsts[(at + by) % firsts.size])
  end

  def first(i); @stock[i][0].name[0, 1].downcase; end
end

class Scene_ShopSearch < Scene_MenuBase
  LAST = []   # the row you were on, for coming back from a shop

  def start
    super
    @help_window = Window_Help.new
    @help_window.viewport = @viewport
    @help_window.y = Graphics.height - @help_window.height
    @stock_window = Window_ShopStock.new(0, @help_window.y)
    @stock_window.viewport = @viewport
    @stock_window.help_window = @help_window
    @stock_window.select(LAST[0]) if LAST[0] && LAST[0] < @stock_window.item_max
    LAST.clear
    @stock_window.set_handler(:ok,     method(:on_ok))
    @stock_window.set_handler(:cancel, method(:return_scene))
  end

  def on_ok
    LAST[0] = @stock_window.index
    goods, only_buy = @stock_window.ways[0][2]
    SceneManager.call(Scene_Shop)
    SceneManager.scene.prepare(goods, only_buy)
  end
end

#==============================================================================
# ** Hotkey
#==============================================================================
class << Input
  alias shopanywhere_update update
  def update
    shopanywhere_update
    ShopAnywhere.poll_key rescue nil
  end
end

class Scene_Map < Scene_Base
  alias shopanywhere_update update
  def update
    shopanywhere_update
    shopanywhere_check_open
  end

  def shopanywhere_check_open
    return unless ShopAnywhere.requested?
    if scene_changing? || $game_map.interpreter.running? || $game_message.visible
      ShopAnywhere.clear_request
      return
    end
    return if $game_player.moving?
    ShopAnywhere.clear_request
    Sound.play_ok
    Scene_ShopAnywhere::LAST.clear
    SceneManager.call(Scene_ShopAnywhere)
  end
end
