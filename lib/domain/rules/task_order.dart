/// Tasks in a column are sorted by a `double`. Dropping a card between two
/// others gives it the midpoint of their orders, so a move writes one
/// document and leaves the rest of the column alone.
///
/// Known limit: each drop into the same gap halves it, so after about 50
/// drops into the very same spot, two cards can end up with the same order
/// and sort arbitrarily until one of them moves. Renumbering the column would
/// fix that, but it means rewriting every card while other people may be
/// dragging them, so it is left as is.
library;

/// The space left between neighbours when there is nothing to fit between.
const orderStep = 1000.0;

/// The order for a card dropped at [index] among cards with [others] as their
/// orders (ascending, without the card being moved).
double orderForIndex(List<double> others, int index) {
  if (others.isEmpty) return orderStep;
  final i = index.clamp(0, others.length);
  if (i == 0) return others.first - orderStep;
  if (i == others.length) return others.last + orderStep;
  return (others[i - 1] + others[i]) / 2;
}

/// The order for a new card at the end of a column whose last card has order
/// [last], or null for an empty column.
double orderAfter(double? last) => last == null ? 0 : last + orderStep;
