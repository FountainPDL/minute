import 'package:flutter/material.dart';

import '../engine/dates.dart';
import '../engine/format.dart';

enum Kind { number, text, multiline, choice }

class Field {
  const Field(this.key, this.label,
      {this.kind = Kind.number, this.initial = '', this.options = const []});
  const Field.text(this.key, this.label, {this.initial = ''})
      : kind = Kind.text,
        options = const [];
  const Field.area(this.key, this.label, {this.initial = ''})
      : kind = Kind.multiline,
        options = const [];
  const Field.pick(this.key, this.label, this.options, {this.initial = ''}) : kind = Kind.choice;

  final String key;
  final String label;
  final Kind kind;
  final String initial;
  final List<String> options;
}

class Inputs {
  Inputs(this._v);
  final Map<String, String> _v;

  String str(String k) => _v[k] ?? '';

  double num(String k, {double? min}) {
    if (str(k).trim().isEmpty) throw const FormatException('Fill in all the numbers');
    final v = parseNumber(str(k));
    if (min != null && v < min) throw FormatException('${str(k)} must be at least ${fmt(min)}');
    return v;
  }

  double positive(String k) {
    final v = num(k);
    if (v <= 0) throw const FormatException('Values must be greater than zero');
    return v;
  }

  int whole(String k, {int min = 0, int max = 1000000000}) {
    final v = num(k);
    if (v != v.roundToDouble() || v < min || v > max) {
      throw FormatException('Enter a whole number from $min to $max');
    }
    return v.toInt();
  }

  DateTime date(String k) => str(k).trim().isEmpty
      ? parseDate(isoDate(DateTime.now()))
      : parseDate(str(k));
}

typedef Results = List<(String, String)>;

class Tool {
  const Tool({
    required this.id,
    required this.name,
    required this.category,
    required this.about,
    this.keywords = '',
    this.fields = const [],
    this.compute,
    this.screen,
    this.note = '',
    this.action = 'Calculate',
    this.saveable = true,
  });

  final String id;
  final String name;
  final String category;
  final String about;
  final String keywords;
  final List<Field> fields;
  final Results Function(Inputs)? compute;
  final WidgetBuilder? screen;

  /// Assumptions and limitations shown under the tool.
  final String note;
  final String action;

  /// False for secrets such as passwords, which are never written to history.
  final bool saveable;

  bool matches(String query) {
    final hay = '$name $category $about $keywords'.toLowerCase();
    return query.toLowerCase().split(RegExp(r'\s+')).every(hay.contains);
  }
}
