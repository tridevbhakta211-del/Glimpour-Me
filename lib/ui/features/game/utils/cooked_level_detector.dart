import "package:watersort/domain/models/tube.dart";

class CookedLevelDetector {
  static bool isLevelSolved(List<Tube> tubes, {int capacity = 4}) {
    for (final tube in tubes) {
      if (tube.colors.isEmpty) continue;
      if (tube.colors.length != capacity) return false;
      final first = tube.colors.first;
      if (tube.colors.any((c) => c != first)) return false;
    }
    return tubes.any((t) => t.colors.isNotEmpty);
  }

  static bool hasAnyValidMove(List<Tube> tubes, {int capacity = 4}) {
    for (int i = 0; i < tubes.length; i++) {
      final from = tubes[i].colors;
      if (from.isEmpty) continue;
      final fromTop = from.last;
      final fromIsUniform = from.every((c) => c == fromTop);

      for (int j = 0; j < tubes.length; j++) {
        if (i == j) continue;
        final to = tubes[j].colors;
        if (to.length >= capacity) continue;

        if (to.isEmpty) {
          if (!fromIsUniform) return true;
        } else if (to.last == fromTop) {
          return true;
        }
      }
    }
    return false;
  }

  static bool isCooked(List<Tube> tubes, {int capacity = 4}) {
    if (isLevelSolved(tubes, capacity: capacity)) return false;
    return !hasAnyValidMove(tubes, capacity: capacity);
  }

  static String boardSignature(List<Tube> tubes, int moveCount) {
    final buf = StringBuffer("$moveCount|");
    for (final t in tubes) {
      buf.write(t.colors.map((c) => c.toString()).join(","));
      buf.write(";");
    }
    return buf.toString();
  }
}
