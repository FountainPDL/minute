class UnitSet {
  const UnitSet(this.id, this.name, this.units);
  final String id;
  final String name;

  /// Unit name to size expressed in the base unit.
  final Map<String, double> units;
}

const unitSets = <UnitSet>[
  UnitSet('length', 'Length', {
    'metre': 1, 'kilometre': 1000, 'centimetre': 0.01, 'millimetre': 0.001,
    'mile': 1609.344, 'yard': 0.9144, 'foot': 0.3048, 'inch': 0.0254,
    'nautical mile': 1852,
  }),
  UnitSet('weight', 'Weight', {
    'kilogram': 1, 'gram': 0.001, 'milligram': 0.000001, 'tonne': 1000,
    'pound': 0.45359237, 'ounce': 0.028349523125, 'stone': 6.35029318,
  }),
  UnitSet('area', 'Area', {
    'square metre': 1, 'square kilometre': 1000000, 'hectare': 10000,
    'acre': 4046.8564224, 'square foot': 0.09290304, 'square inch': 0.00064516,
    'square mile': 2589988.110336,
  }),
  UnitSet('volume', 'Volume', {
    'litre': 1, 'millilitre': 0.001, 'cubic metre': 1000,
    'US gallon': 3.785411784, 'imperial gallon': 4.54609,
    'US quart': 0.946352946, 'US pint': 0.473176473,
  }),
  UnitSet('cooking', 'Cooking', {
    'millilitre': 1, 'US teaspoon': 4.92892159375,
    'US tablespoon': 14.78676478125, 'US cup': 236.5882365,
    'metric cup': 250, 'US fluid ounce': 29.5735295625, 'litre': 1000,
  }),
  UnitSet('speed', 'Speed', {
    'metre/second': 1, 'kilometre/hour': 0.2777777777777778,
    'mile/hour': 0.44704, 'knot': 0.5144444444444445, 'foot/second': 0.3048,
  }),
  UnitSet('pressure', 'Pressure', {
    'pascal': 1, 'kilopascal': 1000, 'bar': 100000, 'atmosphere': 101325,
    'psi': 6894.757293168, 'mmHg': 133.322387415,
  }),
  UnitSet('energy', 'Energy', {
    'joule': 1, 'kilojoule': 1000, 'calorie': 4.184, 'kilocalorie': 4184,
    'watt hour': 3600, 'kilowatt hour': 3600000, 'BTU': 1055.05585262,
  }),
  UnitSet('power', 'Power', {
    'watt': 1, 'kilowatt': 1000, 'megawatt': 1000000,
    'horsepower': 745.6998715822702,
  }),
  UnitSet('data', 'Data storage', {
    'byte': 1, 'kilobyte': 1000, 'megabyte': 1000000, 'gigabyte': 1000000000,
    'terabyte': 1000000000000, 'kibibyte': 1024, 'mebibyte': 1048576,
    'gibibyte': 1073741824, 'bit': 0.125,
  }),
  UnitSet('transfer', 'Transfer speed', {
    'bit/s': 1, 'kilobit/s': 1000, 'megabit/s': 1000000,
    'gigabit/s': 1000000000, 'megabyte/s': 8000000,
  }),
];

const temperatureUnits = ['Celsius', 'Fahrenheit', 'Kelvin'];

double convertTemperature(double v, String from, String to) {
  final c = switch (from) {
    'Fahrenheit' => (v - 32) * 5 / 9,
    'Kelvin' => v - 273.15,
    _ => v,
  };
  if (c < -273.15 - 1e-9) throw const FormatException('Below absolute zero');
  return switch (to) {
    'Fahrenheit' => c * 9 / 5 + 32,
    'Kelvin' => c + 273.15,
    _ => c,
  };
}

double convert(UnitSet set, double v, String from, String to) =>
    v * set.units[from]! / set.units[to]!;
