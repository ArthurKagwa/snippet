import 'package:rc_contract/rc_contract.dart';

import 'card_measure.dart';
import 'festive_state.dart';
import 'verse_scale.dart';

/// Installs [festive] for [now] and drops fit caches when the switch moves,
/// so a card measured without an ornament is not reused once one appears.
void applyFestive(FestiveParse festive, DateTime now) {
  final before = FestiveState.epoch;
  FestiveState.install(
    festive is FestiveReady ? festive.spec : FestiveSpec.off,
    now,
  );
  if (FestiveState.epoch == before) return;
  VerseScales.resetLayoutLimits();
  CardMeasure.clear();
}
