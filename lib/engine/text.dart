import 'dart:convert';
import 'dart:math';

({int words, int characters, int noSpaces, int sentences, int lines, int readingSeconds})
    textStats(String s) {
  final words = RegExp(r'\S+').allMatches(s).length;
  return (
    words: words,
    characters: s.runes.length,
    noSpaces: s.replaceAll(RegExp(r'\s'), '').runes.length,
    sentences: RegExp(r'[^.!?\s][^.!?]*').allMatches(s).length,
    lines: s.isEmpty ? 0 : '\n'.allMatches(s).length + 1,
    readingSeconds: (words * 60 / 200).ceil(),
  );
}

String titleCase(String s) => s.toLowerCase().replaceAllMapped(
    RegExp(r"(^|\s)(\S)"), (m) => '${m[1]}${m[2]!.toUpperCase()}');

String sentenceCase(String s) => s.toLowerCase().replaceAllMapped(
    RegExp(r'(^\s*|[.!?]\s+)([a-z])'), (m) => '${m[1]}${m[2]!.toUpperCase()}');

String removeDuplicateLines(String s) => s.split('\n').toSet().join('\n');

String cleanText(String s) => s
    .split('\n')
    .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
    .where((l) => l.isNotEmpty)
    .join('\n');

String prettyJson(String s) =>
    const JsonEncoder.withIndent('  ').convert(jsonDecode(s));

const _morse = {
  'a': '.-', 'b': '-...', 'c': '-.-.', 'd': '-..', 'e': '.', 'f': '..-.',
  'g': '--.', 'h': '....', 'i': '..', 'j': '.---', 'k': '-.-', 'l': '.-..',
  'm': '--', 'n': '-.', 'o': '---', 'p': '.--.', 'q': '--.-', 'r': '.-.',
  's': '...', 't': '-', 'u': '..-', 'v': '...-', 'w': '.--', 'x': '-..-',
  'y': '-.--', 'z': '--..', '0': '-----', '1': '.----', '2': '..---',
  '3': '...--', '4': '....-', '5': '.....', '6': '-....', '7': '--...',
  '8': '---..', '9': '----.', '.': '.-.-.-', ',': '--..--', '?': '..--..',
};

String toMorse(String s) => s
    .toLowerCase()
    .trim()
    .split(RegExp(r'\s+'))
    .map((w) => w.split('').map((c) => _morse[c] ?? '').where((c) => c.isNotEmpty).join(' '))
    .join(' / ');

String fromMorse(String s) {
  final back = {for (final e in _morse.entries) e.value: e.key};
  return s
      .trim()
      .split('/')
      .map((w) => w.trim().split(RegExp(r'\s+')).map((c) => back[c] ?? '?').join())
      .join(' ');
}

String password(int length, {bool symbols = true, Random? random}) {
  if (length < 8 || length > 128) {
    throw const FormatException('Length must be 8 to 128');
  }
  final r = random ?? Random.secure();
  final groups = [
    'abcdefghijkmnopqrstuvwxyz',
    'ABCDEFGHJKLMNPQRSTUVWXYZ',
    '23456789',
    if (symbols) '!@#\$%^&*-_=+?',
  ];
  final all = groups.join();
  final chars = [
    for (final g in groups) g[r.nextInt(g.length)],
    for (var i = groups.length; i < length; i++) all[r.nextInt(all.length)],
  ]..shuffle(r);
  return chars.join();
}

String uuidV4([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}
