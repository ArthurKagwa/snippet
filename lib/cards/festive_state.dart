import 'package:rc_contract/rc_contract.dart';

/// The ornament switch for this process. Cards read it while they lay out,
/// and the fit search sees the same value, so a dropped ornament is already
/// in the measurement.
abstract final class FestiveState {
  static FestiveSpec spec = FestiveSpec.off;
  static DateTime day = DateTime(2020);
  static int epoch = 0;

  static void install(FestiveSpec next, DateTime now) {
    final date = DateTime(now.year, now.month, now.day);
    if (next == spec && date == day) return;
    spec = next;
    day = date;
    epoch++;
  }

  static OrnamentKind? kind(String styleId) => spec.kindFor(styleId, day);

  /// Back to no ornaments. The epoch moves only when something was showing,
  /// so an already-clear fit cache stays usable.
  static void reset() {
    if (spec == FestiveSpec.off) return;
    spec = FestiveSpec.off;
    day = DateTime(2020);
    epoch++;
  }
}
