/// The four times of day on the greeting card.
enum PartOfDay {
  morning('Good morning,'),
  afternoon('Good afternoon,'),
  evening('Good evening,'),
  night('Good night,');

  const PartOfDay(this.greeting);

  final String greeting;

  /// Morning 05:00–11:59, afternoon 12:00–16:59, evening 17:00–19:59,
  /// night 20:00–04:59.
  static PartOfDay of(DateTime time) => switch (time.hour) {
        >= 5 && < 12 => morning,
        >= 12 && < 17 => afternoon,
        >= 17 && < 20 => evening,
        _ => night,
      };
}
