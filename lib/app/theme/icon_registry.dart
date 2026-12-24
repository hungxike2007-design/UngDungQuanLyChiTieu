import 'package:material_ui/material_ui.dart';

/// Ánh xạ `iconKey` lưu trên Firestore sang bộ Material Rounded vector icon đồng nhất.
abstract final class IconRegistry {
  static const Map<String, IconData> _icons = {
    // Wallets
    'money': Icons.payments_rounded,
    'bank': Icons.account_balance_rounded,
    'wallet': Icons.account_balance_wallet_rounded,
    'credit_card': Icons.credit_card_rounded,
    'piggy_bank': Icons.savings_rounded,
    'coins': Icons.monetization_on_rounded,

    // Expense categories
    'fork_knife': Icons.restaurant_rounded,
    'coffee': Icons.local_cafe_rounded,
    'car': Icons.directions_car_rounded,
    'shopping_cart': Icons.shopping_cart_rounded,
    'house': Icons.home_rounded,
    'lightning': Icons.bolt_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'heartbeat': Icons.favorite_rounded,
    'graduation_cap': Icons.school_rounded,
    'game_controller': Icons.sports_esports_rounded,
    'gift': Icons.card_giftcard_rounded,
    'dots_three_circle': Icons.more_horiz_rounded,

    // Income categories
    'briefcase': Icons.work_rounded,
    'trophy': Icons.emoji_events_rounded,
    'storefront': Icons.storefront_rounded,
    'trend_up': Icons.trending_up_rounded,
    'plus_circle': Icons.add_circle_outline_rounded,

    // Extra customizable icons
    'airplane': Icons.flight_rounded,
    'paw_print': Icons.pets_rounded,
    'baby': Icons.child_care_rounded,
    'barbell': Icons.fitness_center_rounded,
    'device_mobile': Icons.smartphone_rounded,
    'wrench': Icons.build_rounded,
    'music_notes': Icons.music_note_rounded,
    'film_strip': Icons.movie_rounded,
    'book_open': Icons.menu_book_rounded,
    'shield_check': Icons.verified_user_rounded,
    'target': Icons.track_changes_rounded,
    'hand_coins': Icons.volunteer_activism_rounded,
    'repeat': Icons.repeat_rounded,
  };

  static List<String> get availableKeys => _icons.keys.toList();

  static const List<String> colorPaletteHex = [
    '#1E40AF',
    '#2563EB',
    '#0284C7',
    '#0D9488',
    '#059669',
    '#16A34A',
    '#D97706',
    '#EA580C',
    '#DC2626',
    '#E11D48',
    '#DB2777',
    '#9333EA',
    '#7C3AED',
    '#4F46E5',
    '#92400E',
    '#64748B',
  ];

  static IconData getIcon(String key) {
    return _icons[key] ?? Icons.label_rounded;
  }

  static Color parseColor(
    String hex, {
    Color fallback = const Color(0xFF1E40AF),
  }) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final value = int.tryParse('FF$clean', radix: 16);
      if (value != null) return Color(value);
    } else if (clean.length == 8) {
      final value = int.tryParse(clean, radix: 16);
      if (value != null) return Color(value);
    }
    return fallback;
  }
}
