class EstimatorRoomCategories {
  static const rooms = ['Hall', 'Kitchen', 'Bedroom', 'Bathroom', 'Others'];

  static const categoriesByRoom = <String, Set<String>>{
    'Hall': {'tv unit', 'sofa', 'center table'},
    'Kitchen': {'kitchen cabinet', 'dinning table', 'dining table'},
    'Bedroom': {
      'bed',
      'wardrobe',
      'dressing table',
      'side table',
      'study table',
    },
    'Bathroom': {'bathroom'},
    'Others': {'temple', 'chair', 'table', 'lamp', 'cupboard'},
  };

  static String roomForCategory(String category) {
    final normalizedCategory = category.toLowerCase().trim();
    for (final room in rooms) {
      if (room == 'Others') continue;
      if (categoriesByRoom[room]!.contains(normalizedCategory)) return room;
    }
    return 'Others';
  }
}
