import 'dart:async';
import 'package:flutter/widgets.dart';

/// One clock per visible list. Read wall time on each tick and on resume,
/// so suspension and delayed frames never accumulate countdown drift.
class LiveClock extends StatefulWidget {
  const LiveClock({
    super.key,
    required this.builder,
    this.clock = DateTime.now,
  });
  final DateTime Function() clock;
  final Widget Function(DateTime now) builder;

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<LiveClock> with WidgetsBindingObserver {
  Timer? _timer;
  bool _visible = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.of(context);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
    if (_foreground) setState(() {});
  }

  void _sync() {
    _timer?.cancel();
    if (_foreground && _visible) {
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(widget.clock());
}
