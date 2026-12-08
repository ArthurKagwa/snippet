/// Theme, wordmark, and ornaments published for Advent 2026 through
/// Epiphany. [end] dates are exclusive, so 7 January 2027 is the first day
/// these stop on their own. The announcement string cannot expire itself.
const seasonalAppThemeJson =
    '{"primary":"#2433D6","accent":"#D9F75B","background":"#0B0B0D","surface":"#1A1A1F","onPrimary":"#F7F7FF","onAccent":"#10133F","onBackground":"#F7F7FF","onSurface":"#F7F7FF","seasonal":{"start":"2026-12-07","end":"2027-01-07","primary":"#8F1D2C","accent":"#E4C36A","background":"#140C0E","surface":"#2A171C","onPrimary":"#FFF8F2","onAccent":"#1A1206","onBackground":"#FFF8F2","onSurface":"#FFF8F2","secondary":"#1F5C45","onSecondary":"#FFF8F2"}}';

/// Bundled frosted wordmark for the same window as the theme. End is exclusive.
const seasonalAppLogoJson =
    '{"mark":"frost","start":"2026-12-07","end":"2027-01-07"}';

const seasonalFestiveJson =
    '{"enabled":true,"start":"2026-12-07","end":"2027-01-07","styles":{"vigil":"star","dawn":"holly","quill":"snowflake"}}';

/// Last day the announcement, featured list, and seasonal colourways should
/// stay published. The theme and ornaments stop themselves the next morning.
const seasonalContentRemoveOn = '2027-01-07';
