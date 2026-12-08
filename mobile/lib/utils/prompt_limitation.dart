/// Batas prompt AI Search, sama dengan `normalize_prompt` di `llm_searching/filters.py`.
class PromptLimits {
  static const int maxWords = 500;
  static const int maxCharacters = 5000;

  static final RegExp _word = RegExp(r"\S+", unicode: true);

  final int words;
  final int characters;

  PromptLimits._(this.words, this.characters);

  /// Karakter dihitung per code point, seperti `len()` di Python dan
  /// `Array.from(...).length` di web.
  factory PromptLimits.of(String text) => PromptLimits._(_word.allMatches(text).length, text.runes.length);

  bool get overLimit => words > maxWords || characters > maxCharacters;

  /// Pesan kesalahan bila melewati batas, atau null bila aman.
  String? get error {
    if (characters > maxCharacters) return "Maksimal 5.000 karakter, termasuk spasi. Persingkat pencarian.";
    if (words > maxWords) return "Maksimal 500 kata. Kurangi kata sebelum mencari.";
    return null;
  }

  String get label => "$words/$maxWords kata${error == null ? "" : " — $error"}";
}
