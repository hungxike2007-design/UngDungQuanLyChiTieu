/// Cấu hình nhắc nhở thông minh gắn với hồ sơ người dùng trên Firestore.
class ReminderPreferences {
  const ReminderPreferences({
    this.dailyEnabled = false,
    this.dailyHour = 21,
    this.dailyMinute = 0,
    this.skipIfLoggedToday = true,
    this.recurringBillsEnabled = false,
    this.creditDueEnabled = false,
    this.daysBeforeDue = 2,
    this.billReminderHour = 9,
  });

  final bool dailyEnabled;
  final int dailyHour;
  final int dailyMinute;
  final bool skipIfLoggedToday;
  final bool recurringBillsEnabled;
  final bool creditDueEnabled;
  final int daysBeforeDue;
  final int billReminderHour;

  bool get anyEnabled =>
      dailyEnabled || recurringBillsEnabled || creditDueEnabled;

  String get dailyTimeFormatted =>
      '${dailyHour.toString().padLeft(2, '0')}:${dailyMinute.toString().padLeft(2, '0')}';

  factory ReminderPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const ReminderPreferences();
    return ReminderPreferences(
      dailyEnabled: (map['dailyEnabled'] as bool?) ?? false,
      dailyHour: ((map['dailyHour'] as num?)?.toInt() ?? 21).clamp(0, 23),
      dailyMinute: ((map['dailyMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      skipIfLoggedToday: (map['skipIfLoggedToday'] as bool?) ?? true,
      recurringBillsEnabled: (map['recurringBillsEnabled'] as bool?) ?? false,
      creditDueEnabled: (map['creditDueEnabled'] as bool?) ?? false,
      daysBeforeDue: ((map['daysBeforeDue'] as num?)?.toInt() ?? 2).clamp(1, 7),
      billReminderHour:
          ((map['billReminderHour'] as num?)?.toInt() ?? 9).clamp(0, 23),
    );
  }

  Map<String, dynamic> toMap() => {
        'dailyEnabled': dailyEnabled,
        'dailyHour': dailyHour,
        'dailyMinute': dailyMinute,
        'skipIfLoggedToday': skipIfLoggedToday,
        'recurringBillsEnabled': recurringBillsEnabled,
        'creditDueEnabled': creditDueEnabled,
        'daysBeforeDue': daysBeforeDue,
        'billReminderHour': billReminderHour,
      };

  ReminderPreferences copyWith({
    bool? dailyEnabled,
    int? dailyHour,
    int? dailyMinute,
    bool? skipIfLoggedToday,
    bool? recurringBillsEnabled,
    bool? creditDueEnabled,
    int? daysBeforeDue,
    int? billReminderHour,
  }) {
    return ReminderPreferences(
      dailyEnabled: dailyEnabled ?? this.dailyEnabled,
      dailyHour: dailyHour ?? this.dailyHour,
      dailyMinute: dailyMinute ?? this.dailyMinute,
      skipIfLoggedToday: skipIfLoggedToday ?? this.skipIfLoggedToday,
      recurringBillsEnabled:
          recurringBillsEnabled ?? this.recurringBillsEnabled,
      creditDueEnabled: creditDueEnabled ?? this.creditDueEnabled,
      daysBeforeDue: daysBeforeDue ?? this.daysBeforeDue,
      billReminderHour: billReminderHour ?? this.billReminderHour,
    );
  }
}
