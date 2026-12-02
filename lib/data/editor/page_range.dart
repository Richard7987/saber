/// Parses page numbers and ranges like `1, 4-6, 9` (counting from 1)
/// into sorted, unique page indices (counting from 0).
///
/// An empty [input] means all pages.
/// Returns null if [input] is invalid or refers to pages that don't exist.
List<int>? parsePageRange(String input, {required int pageCount}) {
  input = input.trim();
  if (input.isEmpty) return List.generate(pageCount, (i) => i);

  final indices = <int>{};
  for (final part in input.replaceAll('–', '-').split(',')) {
    final bounds = part.split('-').map((bound) => bound.trim()).toList();
    if (bounds.length > 2) return null;

    final start = int.tryParse(bounds.first);
    final end = bounds.length == 2 ? int.tryParse(bounds.last) : start;
    if (start == null || end == null) return null;
    if (start < 1 || end > pageCount || start > end) return null;

    for (var page = start; page <= end; page++) {
      indices.add(page - 1);
    }
  }
  return indices.toList()..sort();
}
