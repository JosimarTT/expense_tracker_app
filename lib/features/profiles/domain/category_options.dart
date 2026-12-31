abstract final class CategoryOptions {
  /// The icons by theme, in the order the category form shows them. Keys are
  /// stored in the database and in backups, so never rename or remove one. To
  /// add an icon, add its key here and an SVG of the same name.
  static const iconGroups = {
    'Food and drink': [
      'grocery',
      'restaurant',
      'coffee',
      'fast_food',
      'pizza',
      'bakery',
      'fruit',
      'meat',
      'ice_cream',
      'beer',
      'wine',
      'lunch_box',
    ],
    'Home and bills': [
      'home',
      'bolt',
      'water',
      'heating',
      'internet',
      'phone',
      'furniture',
      'bed',
      'laundry',
      'cleaning',
      'tools',
      'garden',
      'key',
      'trash',
    ],
    'Transport': [
      'directions_car',
      'bus',
      'train',
      'taxi',
      'bicycle',
      'motorcycle',
      'scooter',
      'fuel',
      'parking',
      'car_repair',
    ],
    'Shopping': [
      'shopping_bag',
      'clothes',
      'shoes',
      'handbag',
      'jewelry',
      'glasses',
      'headphones',
      'camera',
      'gift',
      'package',
    ],
    'Health and care': [
      'health_and_safety',
      'fitness_center',
      'medicine',
      'stethoscope',
      'tooth',
      'hospital',
      'haircut',
      'cosmetics',
      'spa',
      'yoga',
    ],
    'Family and pets': [
      'pets',
      'pet_food',
      'baby',
      'toys',
      'family',
      'heart',
      'wedding',
      'birthday',
      'charity',
    ],
    'Leisure': [
      'movie',
      'subscriptions',
      'television',
      'music',
      'games',
      'books',
      'sports',
      'swimming',
      'art',
      'knitting',
      'ticket',
      'party',
      'camping',
    ],
    'Travel': ['flight', 'hotel', 'beach', 'suitcase', 'map', 'passport'],
    'Work and education': [
      'work',
      'school',
      'office',
      'computer',
      'pencil',
      'calculator',
      'newspaper',
    ],
    'Money and other': [
      'category',
      'payments',
      'piggy_bank',
      'bank',
      'credit_card',
      'coins',
      'investments',
      'tax',
      'insurance',
    ],
  };

  static final iconKeys = {for (final keys in iconGroups.values) ...keys};

  /// Stone, the default for new categories and unknown ones.
  static const neutralColor = 0xFFBDBAB6;

  static const colors = [
    neutralColor,
    0xFF93B7E0, // blue
    0xFF8CCFCB, // teal
    0xFFA3D3A8, // green
    0xFFCFB3E6, // lavender
    0xFFF9BE85, // apricot
    0xFFF79C8C, // coral
    0xFFEBA9C4, // rose
    0xFF8F93DC, // periwinkle
    0xFFC5CC7E, // olive
    0xFFF8DC8C, // butter
    0xFFCDAE92, // sand
  ];
}
