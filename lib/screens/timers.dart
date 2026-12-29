import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';

import '../core/store.dart';
import '../core/ui.dart';

String _clock(Duration d, {bool tenths = false}) {
  String two(int v) => v.toString().padLeft(2, '0');
  final base = '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  return tenths ? '$base.${d.inMilliseconds % 1000 ~/ 100}' : base;
}

class StopwatchScreen extends StatefulWidget {
  const StopwatchScreen({super.key});

  @override
  State<StopwatchScreen> createState() => _StopwatchScreenState();
}

class _StopwatchScreenState extends State<StopwatchScreen> {
  final _watch = Stopwatch();
  final _laps = <Duration>[];
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      if (_watch.isRunning) {
        _watch.stop();
        _tick?.cancel();
      } else {
        _watch.start();
        _tick = Timer.periodic(const Duration(milliseconds: 100), (_) => setState(() {}));
      }
    });
  }

  @override
  Widget build(BuildContext context) => Page(children: [
        Center(child: Text(_clock(_watch.elapsed, tenths: true), style: Theme.of(context).textTheme.displayMedium)),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          FilledButton(onPressed: _toggle, child: Text(_watch.isRunning ? 'Stop' : 'Start')),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _watch.isRunning ? () => setState(() => _laps.insert(0, _watch.elapsed)) : null,
            child: const Text('Lap'),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => setState(() {
              _watch.reset();
              _laps.clear();
            }),
            child: const Text('Reset'),
          ),
        ]),
        for (var i = 0; i < _laps.length; i++)
          ListTile(title: Text('Lap ${_laps.length - i}'), trailing: Text(_clock(_laps[i], tenths: true))),
      ]);
}

/// Countdown, or alternating work/rest when [intervals] is true. Time is taken
/// from the wall clock so it stays correct if the app is in the background.
class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key, this.intervals = false});
  final bool intervals;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  late final _work = TextEditingController(text: widget.intervals ? '25' : '5');
  final _rest = TextEditingController(text: '5');
  Timer? _tick;
  DateTime? _end;
  Duration _left = Duration.zero;
  bool _resting = false;
  int _rounds = 0;

  bool get _running => _end != null;

  @override
  void dispose() {
    _tick?.cancel();
    _work.dispose();
    _rest.dispose();
    super.dispose();
  }

  Duration? _length(TextEditingController c) {
    final m = double.tryParse(c.text);
    if (m == null || m <= 0 || m > 1440) return null;
    return Duration(seconds: (m * 60).round());
  }

  void _start() {
    var span = _left;
    if (span == Duration.zero) {
      final fresh = _length(_resting ? _rest : _work);
      if (fresh == null) {
        toast(context, 'Enter minutes between 0 and 1440');
        return;
      }
      span = fresh;
    }
    setState(() {
      _end = DateTime.now().add(span);
      _left = span;
    });
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) => _update());
  }

  void _pause() {
    _tick?.cancel();
    setState(() {
      _left = _end!.difference(DateTime.now());
      _end = null;
    });
  }

  void _update() {
    final left = _end!.difference(DateTime.now());
    if (left > Duration.zero) {
      setState(() => _left = left);
      return;
    }
    _tick?.cancel();
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
    final wasWork = !_resting;
    setState(() {
      _end = null;
      _left = Duration.zero;
      if (widget.intervals) _resting = !_resting;
      if (wasWork) _rounds++;
    });
    StoreScope.of(context).useful();
    toast(context, widget.intervals ? (wasWork ? 'Time to rest' : 'Back to work') : 'Time is up');
  }

  void _reset() {
    _tick?.cancel();
    setState(() {
      _end = null;
      _left = Duration.zero;
      _resting = false;
      _rounds = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _left > Duration.zero ? _left : _length(_resting ? _rest : _work) ?? Duration.zero;
    return Page(children: [
      if (widget.intervals) Center(child: Text('${_resting ? 'Rest' : 'Work'} · rounds done: $_rounds')),
      Center(child: Text(_clock(shown + const Duration(milliseconds: 999)), style: Theme.of(context).textTheme.displayMedium)),
      const SizedBox(height: 16),
      TextField(
        controller: _work,
        enabled: !_running,
        keyboardType: TextInputType.number,
        onChanged: (_) => setState(() => _left = Duration.zero),
        decoration: InputDecoration(labelText: widget.intervals ? 'Work minutes' : 'Minutes'),
      ),
      if (widget.intervals) ...[
        const SizedBox(height: 12),
        TextField(
          controller: _rest,
          enabled: !_running,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Rest minutes'),
        ),
      ],
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        FilledButton(onPressed: _running ? _pause : _start, child: Text(_running ? 'Pause' : 'Start')),
        const SizedBox(width: 8),
        TextButton(onPressed: _reset, child: const Text('Reset')),
      ]),
      const Padding(
        padding: EdgeInsets.only(top: 16),
        child: Text('Keep this screen open. This version does not ring when the app is closed.'),
      ),
    ]);
  }
}
