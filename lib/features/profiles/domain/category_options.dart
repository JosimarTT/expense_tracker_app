abstract final class CategoryPresentationOptions {
  static const iconKeys = {
    'category',
    'payments',
    'home',
    'grocery',
    'directions_car',
    'restaurant',
    'movie',
    'health_and_safety',
    'school',
    'shopping_bag',
    'pets',
    'flight',
    'bolt',
    'subscriptions',
    'fitness_center',
    'work',
  };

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
