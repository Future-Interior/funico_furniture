class EstimatorRoomCategories {
  static const rooms = ['Hall', 'Kitchen', 'Bedroom', 'Bathroom', 'Others'];

  static const categoryOptionsByRoom = <String, List<String>>{
    'Hall': [
      'TV Unit',
      'Sofa',
      'Mandir',
      'Centre Table',
      'Dining Table',
      'Decorative Wall',
      'Wallpaper',
      'Ceiling Pop',
      'Door',
      'Safety Door',
      'AC Panelling',
    ],
    'Kitchen': [
      'Upper Cabinet',
      'Shutter',
      'Crockery Set',
      'Slim Slider',
      'Sitting Counter',
      'Sliding Door',
    ],
    'Bedroom': [
      'Bed',
      'Bed with Full Height Wardrobe',
      'Wallpaper',
      'Side Table',
      'Dressing Table',
      'Study Table',
      'Wardrobe',
      'Ceiling',
      'AC Panelling',
    ],
    'Bathroom': ['Common Washroom', 'Sliding Glass', 'Master Washroom'],
    'Others': [
      'Grass',
      'Chair',
      'Swing',
      'Ceiling',
      'Painting',
      'Wallpaper',
      'Shoe Rack',
      'Panelling/Decorative',
      'Safety Door',
    ],
  };

  static const categoriesByRoom = <String, Set<String>>{
    'Hall': {
      'tv unit',
      'sofa',
      'mandir',
      'temple',
      'centre table',
      'center table',
      'dining table',
      'decorative wall',
      'wallpaper',
      'ceiling pop',
      'door',
      'safety door',
      'ac panelling',
    },
    'Kitchen': {
      'kitchen cabinet',
      'upper cabinet',
      'shutter',
      'crockery set',
      'slim slider',
      'sitting counter',
      'sliding door',
      'dinning table',
      'dining table',
    },
    'Bedroom': {
      'bed',
      'bed with full height wardrobe',
      'wallpaper',
      'wardrobe',
      'dressing table',
      'side table',
      'study table',
      'ceiling',
      'ac panelling',
    },
    'Bathroom': {
      'bathroom',
      'common washroom',
      'sliding glass',
      'master washroom',
    },
    'Others': {
      'temple',
      'chair',
      'table',
      'lamp',
      'cupboard',
      'grass',
      'swing',
      'ceiling',
      'painting',
      'wallpaper',
      'shoe rack',
      'panelling/decorative',
      'safety door',
    },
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
