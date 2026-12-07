/// A reference the app can resolve, such as `PSA 46:10` or `LAM 3:22-23`.
class VerseRef {
  const VerseRef(this.bookId, this.chapter, this.startVerse, [this.endVerse]);

  final String bookId;
  final int chapter;
  final int startVerse;
  final int? endVerse;

  static final _pattern = RegExp(r'^([0-9A-Z]{3})\s+(\d+):(\d+)(?:-(\d+))?$');

  /// Book ids are the bundled 3-letter codes. A range may not run backwards.
  static VerseRef? tryParse(String ref) {
    final match = _pattern.firstMatch(ref.trim().toUpperCase());
    if (match == null) return null;
    final start = int.parse(match.group(3)!);
    final end = match.group(4) == null ? null : int.parse(match.group(4)!);
    if (end != null && end < start) return null;
    return VerseRef(match.group(1)!, int.parse(match.group(2)!), start, end);
  }

  String get ref =>
      '$bookId $chapter:$startVerse${endVerse == null ? '' : '-$endVerse'}';

  @override
  bool operator ==(Object other) => other is VerseRef && other.ref == ref;

  @override
  int get hashCode => ref.hashCode;
}
