# For the map tools: which maps are part of the world. Maps are filed under
# each other in the editor, so a few parents stand for everything below them.
module Areas
  INFOS = load_data('Data/MapInfos.rvdata2')

  # The Chaos Dungeon's floors and its bosses' rooms: drawn at random.
  DUNGEON = [204, 205, 206, 237, 248, 262, 281, 293, 306]
  # Only on the way to an ending: the attic (48), Little Girl's Nightmare (49),
  # past the Throne of Winterbell (362, 363, 369-372), the Liddell house (378).
  ENDINGS = [48, 49, 362, 363, 369, 370, 371, 372, 378]
  # Nobody walks through these: prologue and endings (7), tests, cutscenes, the
  # gallery (100), the sinking hotel (199), Ashes Reignited (407), and rooms
  # that are the same as another one.
  NOWHERE = [7, 29, 100, 183, 185, 199, 201, 280, 407, 364, 365, 366, 367, 368, 373]

  # The same place later in the story, on a map of its own: the Beach of Grief
  # once it's flooded. Not on the World Map, but you do walk through it.
  AGAIN = { 201 => 26 }

  # :world, :ending, :dungeon or :nowhere. The nearest one up the list counts.
  def self.kind(id)
    20.times do
      return :nowhere if NOWHERE.include?(id)
      return :ending  if ENDINGS.include?(id)
      return :dungeon if DUNGEON.include?(id)
      return :world   unless INFOS[id] && INFOS[id].parent_id > 0
      id = INFOS[id].parent_id
    end
  end
end
