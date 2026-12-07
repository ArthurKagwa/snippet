import 'package:rc_contract/rc_contract.dart';

import '../cards/card_content.dart';
import '../cards/card_style_overrides.dart';
import '../data/bible_models.dart';
import 'android_update_policy.dart';

/// Remotely updatable content (verse suggestions, announcements, styles).
class ContentConfig {
  const ContentConfig({
    this.verseCalendar = const {},
    this.fallbackVerse = genesisFallback,
    this.announcement,
    this.cardStyles = CardStyleOverrides.none,
    this.inviteMessage = defaultInviteMessage,
    this.shareCaption = defaultShareCaption,
    this.androidUpdate = AndroidUpdatePolicy.none,
    this.theme = const ThemeAbsent(),
    this.logo = const LogoAbsent(),
    this.festive = const FestiveAbsent(),
  });

  /// Verse of the day by local date key (see [localDateKey]).
  final Map<String, FeaturedVerse> verseCalendar;

  /// The verse for days missing from [verseCalendar].
  final FeaturedVerse fallbackVerse;
  final String? announcement;

  /// Changes to the bundled card styles; see CardCatalog.apply.
  final CardStyleOverrides cardStyles;

  /// Text sent by "Invite a friend".
  final String inviteMessage;

  /// Caption sent with a shared card. `{reference}` (Psalm 46:10),
  /// `{translation}` (KJV), `{verse}` (the verse text) and
  /// `{reference_line}` (PSALM 46:10 · KJV) are filled in.
  final String shareCaption;

  /// When Android builds older than [AndroidUpdatePolicy.minBuild] must update.
  /// [AndroidUpdatePolicy.none] means this install is allowed.
  final AndroidUpdatePolicy androidUpdate;

  /// Chrome colours. [ThemeAbsent] and [ThemeInvalid] leave the built-in theme.
  final ThemeParse theme;

  /// Optional home wordmark. [LogoAbsent] keeps the drawn mark.
  final LogoParse logo;

  /// Seasonal ornaments. [FestiveAbsent] draws none.
  final FestiveParse festive;

  String captionFor(CardContent content) => shareCaption
      .replaceAll('{reference_line}', content.referenceLine)
      .replaceAll('{reference}', content.reference)
      .replaceAll('{translation}', content.translation)
      .replaceAll('{verse}', content.text)
      .trim();

  FeaturedVerse? verseOfTheDay(DateTime day) =>
      verseCalendar[localDateKey(day)];
}

/// `2026-10-21` for the phone's local calendar day of [day].
String localDateKey(DateTime day) => formatIsoDate(day);

class FeaturedVerse {
  const FeaturedVerse(
    this.bookId,
    this.chapter,
    this.startVerse, [
    this.endVerse,
  ]);

  final String bookId;
  final int chapter;
  final int startVerse;
  final int? endVerse;

  /// Parses a reference like `PSA 46:10` or `LAM 3:22-23` (book ids as in
  /// the Bible assets). Returns null when it doesn't match.
  static FeaturedVerse? tryParse(String ref) {
    final parsed = VerseRef.tryParse(ref);
    if (parsed == null) return null;
    return FeaturedVerse(
      parsed.bookId,
      parsed.chapter,
      parsed.startVerse,
      parsed.endVerse,
    );
  }

  /// The reference [tryParse] reads back.
  String get ref =>
      '$bookId $chapter:$startVerse${endVerse == null ? '' : '-$endVerse'}';

  VerseRange get range => VerseRange(
    bookId: bookId,
    chapter: chapter,
    startVerse: startVerse,
    endVerse: endVerse,
  );
}

/// Source of hot-updatable content.
///
/// [LocalContentConfigService] serves the bundled defaults;
/// FirebaseContentConfigService serves Firebase Remote Config.
abstract class ContentConfigService {
  /// The config to use now. May be the last fetch.
  Future<ContentConfig> load();

  /// Reads again. A failed refresh should throw or return the last good
  /// config, never a made-up update requirement.
  Future<ContentConfig> refresh();
}

const defaultInviteMessage =
    "I've been turning Bible verses into quote cards with Snippet. "
    'Try it: https://snippetverses.app';

const defaultShareCaption = '{reference_line}';

/// Used when the calendar and the configured fallback both miss.
const genesisFallback = FeaturedVerse('GEN', 1, 1);

/// Bundled content, also the Remote Config defaults. The calendar is empty,
/// so until Remote Config arrives every day is the fallback, Genesis 1:1.
const defaultContentConfig = ContentConfig();

class LocalContentConfigService implements ContentConfigService {
  const LocalContentConfigService();

  @override
  Future<ContentConfig> load() async => defaultContentConfig;

  @override
  Future<ContentConfig> refresh() => load();
}
