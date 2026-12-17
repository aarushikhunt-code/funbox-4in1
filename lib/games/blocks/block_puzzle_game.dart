import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart';

import '../../core/arcade_game.dart';
import '../../core/prefs.dart';

class _Piece {
  _Piece(this.cells, this.color)
    : w = cells.map((c) => c.x).reduce(math.max) + 1,
      h = cells.map((c) => c.y).reduce(math.max) + 1;
  final List<math.Point<int>> cells;
  final Color color;
  final int w, h;
}

class _Clearing {
  _Clearing(this.col, this.row, this.color, this.delay);
  final int col, row;
  final Color color;
  double delay;
  double t = 0;
}

/// Drag pieces onto an 8x8 board. Fill rows or columns to clear them.
class BlockPuzzleGame extends ArcadeGame with DragCallbacks {
  static const n = 8;

  static const _shapes = <List<String>>[
    ['X'],
    ['XX'],
    ['X', 'X'],
    ['XXX'],
    ['X', 'X', 'X'],
    ['XXXX'],
    ['X', 'X', 'X', 'X'],
    ['XXXXX'],
    ['X', 'X', 'X', 'X', 'X'],
    ['XX', 'XX'],
    ['XX', 'XX'],
    ['XXX', 'XXX', 'XXX'],
    ['X.', 'XX'],
    ['.X', 'XX'],
    ['XX', 'X.'],
    ['XX', '.X'],
    ['X.', 'X.', 'XX'],
    ['.X', '.X', 'XX'],
    ['XX', 'X.', 'X.'],
    ['XXX', 'X..'],
    ['XXX', '..X'],
    ['X..', 'XXX'],
    ['XXX', '.X.'],
    ['.X.', 'XXX'],
    ['X.', 'XX', 'X.'],
    ['XX.', '.XX'],
    ['.XX', 'XX.'],
    ['X.', 'XX', '.X'],
    ['XXX', 'X..', 'X..'],
    ['XXX', '..X', '..X'],
    ['X..', 'X..', 'XXX'],
  ];

  static const _colors = [
    Color(0xFFFF6B6B),
    Color(0xFFFFA94D),
    Color(0xFFFFD43B),
    Color(0xFF69DB7C),
    Color(0xFF4DABF7),
    Color(0xFF9775FA),
    Color(0xFFF783AC),
    Color(0xFF38D9A9),
  ];

  @override
  String get gameId => 'blocks';

  final List<List<Color?>> _grid = List.generate(
    n,
    (_) => List<Color?>.filled(n, null),
  );
  final List<_Piece?> _tray = [null, null, null];
  final List<_Clearing> _clearing = [];

  late Rect _board;
  double _cell = 40;
  late Rect _trayRect;

  int? _dragIdx;
  Offset _dragPos = Offset.zero;
  math.Point<int>? _snap;
  int _streak = 0;
  double _overTimer = -1;

  @override
  void layout(Vector2 size) {
    final availH = size.y - hudHeight - bottomInset;
    _cell = math.min((size.x - 28) / n, availH * 0.6 / n);
    final bw = _cell * n;
    final top = hudHeight + math.max(16, availH * 0.04);
    _board = Rect.fromLTWH((size.x - bw) / 2, top, bw, bw);
    _trayRect = Rect.fromLTRB(
      0,
      _board.bottom + 16,
      size.x,
      size.y - bottomInset - 8,
    );
  }

  @override
  void resetGame() {
    for (final row in _grid) {
      row.fillRange(0, n, null);
    }
    _clearing.clear();
    _dragIdx = null;
    _snap = null;
    _streak = 0;
    _overTimer = -1;
    _refill();
  }

  // ------------------------------------------------------------- pieces

  _Piece _randomPiece() {
    final s = _shapes[rnd.nextInt(_shapes.length)];
    final cells = <math.Point<int>>[];
    for (var y = 0; y < s.length; y++) {
      for (var x = 0; x < s[y].length; x++) {
        if (s[y][x] == 'X') cells.add(math.Point(x, y));
      }
    }
    return _Piece(cells, _colors[rnd.nextInt(_colors.length)]);
  }

  void _refill() {
    for (var attempt = 0; attempt < 40; attempt++) {
      for (var i = 0; i < 3; i++) {
        _tray[i] = _randomPiece();
      }
      if (_tray.any((p) => p != null && _fitsAnywhere(p))) return;
    }
  }

  bool _fits(_Piece p, int col, int row) {
    for (final c in p.cells) {
      final x = col + c.x, y = row + c.y;
      if (x < 0 || y < 0 || x >= n || y >= n) return false;
      if (_grid[y][x] != null) return false;
    }
    return true;
  }

  bool _fitsAnywhere(_Piece p) {
    for (var r = 0; r <= n - p.h; r++) {
      for (var c = 0; c <= n - p.w; c++) {
        if (_fits(p, c, r)) return true;
      }
    }
    return false;
  }

  // -------------------------------------------------------------- input

  Offset _pieceOrigin(_Piece p) {
    // The dragged piece floats above the finger so it stays visible.
    final cx = _dragPos.dx - p.w * _cell / 2;
    final cy = _dragPos.dy - p.h * _cell - _cell * 1.2;
    return Offset(cx, cy);
  }

  void _updateSnap() {
    final i = _dragIdx;
    if (i == null) return;
    final p = _tray[i]!;
    final o = _pieceOrigin(p);
    final col = ((o.dx - _board.left) / _cell).round();
    final row = ((o.dy - _board.top) / _cell).round();
    final s = _fits(p, col, row) ? math.Point(col, row) : null;
    if (s != _snap && s != null) Haptics.select();
    _snap = s;
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (isOver || _dragIdx != null) return;
    final p = event.canvasPosition;
    if (p.y < _board.bottom - _cell) return;
    final idx = (p.x / (size.x / 3)).floor().clamp(0, 2);
    if (_tray[idx] == null) return;
    _dragIdx = idx;
    _dragPos = p.toOffset();
    _updateSnap();
    Haptics.light();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (_dragIdx == null) return;
    _dragPos = event.canvasEndPosition.toOffset();
    _updateSnap();
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _release();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    _dragIdx = null;
    _snap = null;
  }

  void _release() {
    final i = _dragIdx;
    final s = _snap;
    _dragIdx = null;
    _snap = null;
    if (i == null || s == null || isOver) return;
    final p = _tray[i]!;
    _place(p, s.x, s.y);
    _tray[i] = null;
    if (_tray.every((t) => t == null)) _refill();
    if (!_tray.any((t) => t != null && _fitsAnywhere(t))) _overTimer = 0.8;
  }

  void _place(_Piece p, int col, int row) {
    for (final c in p.cells) {
      _grid[row + c.y][col + c.x] = p.color;
    }
    addScore(p.cells.length);
    Haptics.light();

    final rows = <int>[];
    final cols = <int>[];
    for (var r = 0; r < n; r++) {
      if (_grid[r].every((c) => c != null)) rows.add(r);
    }
    for (var c = 0; c < n; c++) {
      var full = true;
      for (var r = 0; r < n; r++) {
        if (_grid[r][c] == null) {
          full = false;
          break;
        }
      }
      if (full) cols.add(c);
    }

    final lines = rows.length + cols.length;
    if (lines == 0) {
      _streak = 0;
      return;
    }
    _streak++;
    final cleared = <int>{};
    void clearCell(int c, int r, double delay) {
      if (!cleared.add(r * n + c)) return;
      _clearing.add(_Clearing(c, r, _grid[r][c]!, delay));
    }

    for (final r in rows) {
      for (var c = 0; c < n; c++) {
        clearCell(c, r, c * 0.025);
      }
    }
    for (final c in cols) {
      for (var r = 0; r < n; r++) {
        clearCell(c, r, r * 0.025);
      }
    }
    for (final k in cleared) {
      _grid[k ~/ n][k % n] = null;
    }

    final points = 10 * lines * lines + (_streak - 1) * 10;
    addScore(points);
    final centre = Vector2(
      _board.left + (col + p.w / 2) * _cell,
      _board.top + (row + p.h / 2) * _cell,
    );
    popText(centre, '+$points', const Color(0xFFFFFFFF), fontSize: 30);
    final words = ['', 'Nice!', 'Great!', 'Amazing!', 'Incredible!'];
    var msg = words[math.min(lines, 4)];
    if (_streak > 1) msg = '$msg  Combo x$_streak';
    banner.value = msg;
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (banner.value == msg) banner.value = null;
    });
    lines > 1 ? Haptics.medium() : Haptics.light();

    if (_grid.every((r) => r.every((c) => c == null))) {
      addScore(300);
      banner.value = 'Board Clear! +300';
    }
  }

  // ------------------------------------------------------------- update

  @override
  void update(double dt) {
    super.update(dt);
    for (var i = _clearing.length - 1; i >= 0; i--) {
      final c = _clearing[i];
      if (c.delay > 0) {
        c.delay -= dt;
        if (c.delay <= 0) {
          burst(
            Vector2(
              _board.left + (c.col + 0.5) * _cell,
              _board.top + (c.row + 0.5) * _cell,
            ),
            c.color,
            count: 6,
            speed: 200,
            radius: 4,
          );
        }
        continue;
      }
      c.t += dt * 3.5;
      if (c.t >= 1) _clearing.removeAt(i);
    }
    if (_overTimer > 0) {
      _overTimer -= dt;
      if (_overTimer <= 0) endGame();
    }
  }

  // ------------------------------------------------------------- render

  final Paint _paint = Paint()..isAntiAlias = true;

  void _block(Canvas c, Rect r, Color color, [double alpha = 1]) {
    final rr = RRect.fromRectAndRadius(
      r.deflate(1.5),
      Radius.circular(r.width * 0.18),
    );
    _paint
      ..style = PaintingStyle.fill
      ..color = Color.lerp(
        color,
        const Color(0xFF000000),
        0.25,
      )!.withValues(alpha: alpha);
    c.drawRRect(rr, _paint);
    final inner = RRect.fromRectAndRadius(
      Rect.fromLTRB(rr.left, rr.top, rr.right, rr.bottom - r.height * 0.1),
      Radius.circular(r.width * 0.18),
    );
    _paint.color = color.withValues(alpha: alpha);
    c.drawRRect(inner, _paint);
    _paint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.35 * alpha);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          rr.left + r.width * 0.12,
          rr.top + r.height * 0.1,
          r.width * 0.6,
          r.height * 0.16,
        ),
        Radius.circular(r.width * 0.1),
      ),
      _paint,
    );
  }

  Rect _cellRect(int c, int r) => Rect.fromLTWH(
    _board.left + c * _cell,
    _board.top + r * _cell,
    _cell,
    _cell,
  );

  @override
  void render(Canvas canvas) {
    paintBackground(
      canvas,
      size,
      const Color(0xFF283C86),
      const Color(0xFF15193A),
    );

    // Board.
    _paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFF101433);
    canvas.drawRRect(
      RRect.fromRectAndRadius(_board.inflate(8), const Radius.circular(16)),
      _paint,
    );
    _paint.color = const Color(0xFF1E2452);
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            _cellRect(c, r).deflate(2),
            Radius.circular(_cell * 0.15),
          ),
          _paint,
        );
      }
    }

    // Lines the current drop would complete.
    final preview = <int>{};
    final dragging = _dragIdx != null ? _tray[_dragIdx!] : null;
    final snap = _snap;
    if (dragging != null && snap != null) {
      final filled = <int>{
        for (final c in dragging.cells) (snap.y + c.y) * n + snap.x + c.x,
      };
      bool occupied(int c, int r) =>
          _grid[r][c] != null || filled.contains(r * n + c);
      for (var r = 0; r < n; r++) {
        if (List.generate(n, (c) => occupied(c, r)).every((e) => e)) {
          for (var c = 0; c < n; c++) {
            preview.add(r * n + c);
          }
        }
      }
      for (var c = 0; c < n; c++) {
        if (List.generate(n, (r) => occupied(c, r)).every((e) => e)) {
          for (var r = 0; r < n; r++) {
            preview.add(r * n + c);
          }
        }
      }
    }

    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final col = _grid[r][c];
        if (col == null) continue;
        _block(
          canvas,
          _cellRect(c, r),
          preview.contains(r * n + c) ? dragging!.color : col,
        );
      }
    }
    for (final cl in _clearing) {
      final k = cl.delay > 0 ? 0.0 : cl.t;
      final rect = _cellRect(cl.col, cl.row);
      final s = 1 - k;
      _block(
        canvas,
        Rect.fromCenter(
          center: rect.center,
          width: rect.width * s,
          height: rect.height * s,
        ),
        Color.lerp(
          cl.color,
          const Color(0xFFFFFFFF),
          cl.delay > 0 ? 0.4 : 0.6,
        )!,
        (1 - k).clamp(0, 1),
      );
    }
    if (dragging != null && snap != null) {
      for (final c in dragging.cells) {
        _block(
          canvas,
          _cellRect(snap.x + c.x, snap.y + c.y),
          dragging.color,
          0.35,
        );
      }
    }

    // Tray.
    final slotW = size.x / 3;
    final trayCell = math.min(_cell * 0.55, (_trayRect.height - 20) / 5);
    for (var i = 0; i < 3; i++) {
      final p = _tray[i];
      if (p == null || i == _dragIdx) continue;
      final fits = _fitsAnywhere(p);
      final cx = slotW * (i + 0.5);
      final cy = _trayRect.center.dy;
      final ox = cx - p.w * trayCell / 2;
      final oy = cy - p.h * trayCell / 2;
      for (final c in p.cells) {
        _block(
          canvas,
          Rect.fromLTWH(
            ox + c.x * trayCell,
            oy + c.y * trayCell,
            trayCell,
            trayCell,
          ),
          fits ? p.color : const Color(0xFF5C6088),
        );
      }
    }

    // Dragged piece.
    if (dragging != null) {
      final o = _pieceOrigin(dragging);
      for (final c in dragging.cells) {
        _block(
          canvas,
          Rect.fromLTWH(o.dx + c.x * _cell, o.dy + c.y * _cell, _cell, _cell),
          dragging.color,
        );
      }
    }

    super.render(canvas);
  }
}
