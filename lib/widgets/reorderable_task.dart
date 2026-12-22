import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import '../models/todo.dart';
import 'panel_style.dart';

/// One long-press gesture for both grids and lists. A quick horizontal
/// swipe still belongs to the Dismissible inside.
class ReorderableTask extends StatefulWidget {
  const ReorderableTask({
    super.key,
    required this.todo,
    required this.child,
    required this.onDrop,
    required this.onMove,
    required this.index,
    required this.length,
  });

  final Todo todo;
  final Widget child;
  final ValueChanged<Todo> onDrop;
  final ValueChanged<int> onMove;
  final int index;
  final int length;

  @override
  State<ReorderableTask> createState() => _ReorderableTaskState();
}

class _ReorderableTaskState extends State<ReorderableTask>
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  final _overlay = OverlayPortalController();
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  Offset? _pointer;
  _ReorderableTaskState? _target;
  bool _highlighted = false;

  @override
  bool get wantKeepAlive => _pointer != null;

  // The item beneath a stationary pointer changes as the viewport scrolls.
  // Re-test on scroll and release, independently of pointer-move events.
  _ReorderableTaskState? _hit(Offset point) {
    final hit = HitTestResult();
    WidgetsBinding.instance.hitTestInView(hit, point, View.of(context).viewId);
    for (final entry in hit.path) {
      if (entry.target case RenderMetaData(
        metaData: final _ReorderableTaskState tile,
      )) {
        return tile == this ? null : tile;
      }
    }
    return null;
  }

  void _highlight(_ReorderableTaskState? target) {
    if (target == _target) return;
    final old = _target;
    if (old != null && old.mounted) {
      old.setState(() => old._highlighted = false);
    }
    _target = target;
    if (target != null) target.setState(() => target._highlighted = true);
  }

  void _start(LongPressStartDetails details) {
    Feedback.forLongPress(context);
    setState(() => _pointer = details.globalPosition);
    updateKeepAlive();
    _overlay.show();
    _lastTick = Duration.zero;
    (_ticker ??= createTicker(_scroll)).start();
  }

  void _scroll(Duration time) {
    final point = _pointer;
    if (point == null) return;
    final dt =
        (time - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = time;
    final scrollable = Scrollable.of(context);
    final box = scrollable.context.findRenderObject()! as RenderBox;
    final y = box.globalToLocal(point).dy;
    final edge = (box.size.height / 4).clamp(1.0, 56.0);
    final pressure =
        (y - (box.size.height - edge)).clamp(0.0, edge) -
        (edge - y).clamp(0.0, edge);
    final pos = scrollable.position;
    final offset = (pos.pixels + pressure * 8 * dt).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    if (offset == pos.pixels) return;
    pos.jumpTo(offset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pointer != null) _highlight(_hit(_pointer!));
    });
  }

  void _finish([Offset? position]) {
    if (_pointer == null) return;
    final target = position == null ? null : _hit(position);
    _ticker?.stop();
    _overlay.hide();
    _highlight(null);
    setState(() => _pointer = null);
    updateKeepAlive();
    target?.widget.onDrop(widget.todo);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (widget.length < 2) return widget.child;
    return Semantics(
      hint: '长按拖动调整顺序',
      customSemanticsActions: {
        if (widget.index > 0)
          const CustomSemanticsAction(label: '前移'): () => widget.onMove(-1),
        if (widget.index + 1 < widget.length)
          const CustomSemanticsAction(label: '后移'): () => widget.onMove(1),
      },
      child: MetaData(
        metaData: this,
        behavior: HitTestBehavior.opaque,
        child: GestureDetector(
          onLongPressStart: _start,
          onLongPressMoveUpdate: (details) {
            setState(() => _pointer = details.globalPosition);
            _highlight(_hit(details.globalPosition));
          },
          onLongPressEnd: (details) => _finish(details.globalPosition),
          onLongPressCancel: () => _finish(),
          child: OverlayPortal(
            controller: _overlay,
            overlayChildBuilder: _feedback,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border:
                    _highlighted
                        ? Border.all(color: PanelStyle.mint, width: 2)
                        : null,
              ),
              child: Opacity(
                opacity: _pointer == null ? 1 : .3,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _feedback(BuildContext context) {
    final pointer = _pointer!;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final local = overlay.globalToLocal(pointer);
    return Positioned(
      left: (local.dx - 84).clamp(0.0, overlay.size.width - 168),
      top: local.dy < 68 ? local.dy + 16 : local.dy - 58,
      child: IgnorePointer(
        child: Material(
          color: PanelStyle.surface,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: PanelStyle.mint),
          ),
          child: SizedBox(
            width: 168,
            height: 48,
            child: Row(
              children: [
                const SizedBox(width: 8),
                const Icon(
                  Icons.drag_indicator,
                  color: PanelStyle.mint,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.todo.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: PanelStyle.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
