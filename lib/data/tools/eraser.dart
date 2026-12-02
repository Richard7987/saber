import 'dart:ui';

import 'package:saber/components/canvas/_circle_stroke.dart';
import 'package:saber/components/canvas/_rectangle_stroke.dart';
import 'package:saber/components/canvas/_stroke.dart';

import 'package:saber/data/tools/_tool.dart';
import 'package:sbn/tool_id.dart';

double square(double x) => x * x;
double sqrDistanceBetween(Offset p1, Offset p2) =>
    square(p1.dx - p2.dx) + square(p1.dy - p2.dy);

class Eraser extends Tool {
  final double size;
  late final double sqrSize = square(size);

  List<Stroke> _erased = [];
  List<Stroke> _added = [];

  new({this.size = 10});

  @override
  ToolId get toolId => .eraser;

  /// Returns any [strokes] that are close to the given [eraserPos].
  List<Stroke> checkForOverlappingStrokes(
    Offset eraserPos,
    List<Stroke> strokes,
  ) {
    final List<Stroke> overlapping = [];
    for (int i = 0; i < strokes.length; i++) {
      final stroke = strokes[i];
      if (_shouldStrokeBeErased(eraserPos, stroke, sqrSize)) {
        overlapping.add(stroke);
        _recordErased(stroke);
      }
    }
    return overlapping;
  }

  /// Erases only the parts of [strokes] close to [eraserPos].
  ///
  /// Returns each affected stroke with the strokes that should replace it,
  /// which are empty if the whole stroke was erased.
  /// Shapes are always erased whole.
  List<({Stroke stroke, List<Stroke> parts})> erasePartially(
    Offset eraserPos,
    List<Stroke> strokes,
  ) {
    final result = <({Stroke stroke, List<Stroke> parts})>[];
    for (final stroke in strokes) {
      if (!_shouldStrokeBeErased(eraserPos, stroke, sqrSize)) continue;

      final List<Stroke> parts;
      if (stroke is CircleStroke || stroke is RectangleStroke) {
        parts = const [];
      } else {
        // Reaching the edge of a thick stroke is enough to erase there
        parts = stroke.eraseAround(eraserPos, size + stroke.options.size / 2);
        if (parts.length == 1 && identical(parts.single, stroke)) continue;
      }

      _recordErased(stroke);
      _added.addAll(parts);
      result.add((stroke: stroke, parts: parts));
    }
    return result;
  }

  void _recordErased(Stroke stroke) {
    // Parts created earlier in this drag were never in the history
    if (!_added.remove(stroke)) _erased.add(stroke);
  }

  /// Returns the strokes that have been erased during this drag,
  /// and the parts of them that were left (with a partial eraser).
  ({List<Stroke> erased, List<Stroke> added}) onDragEnd() {
    final result = (erased: _erased, added: _added);
    _erased = [];
    _added = [];
    return result;
  }

  static bool _shouldStrokeBeErased(
    Offset eraserPos,
    Stroke stroke,
    double sqrSize,
  ) {
    if (stroke.length <= 3) {
      if (stroke.lowQualityPath.contains(eraserPos)) return true;
    }

    /// skip checking every few vertices for performance
    final int verticesToSkip = switch (stroke.lowQualityPolygon.length) {
      < 100 => 0,
      < 1000 => 1,
      _ => 2,
    };

    for (
      int i = 0;
      i < stroke.lowQualityPolygon.length;
      i += verticesToSkip + 1
    ) {
      final Offset strokeVertex = stroke.lowQualityPolygon[i];
      if (sqrDistanceBetween(strokeVertex, eraserPos) <= sqrSize) return true;
    }
    return false;
  }
}
