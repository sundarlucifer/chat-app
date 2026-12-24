/// Temporary: proves the coverage gate counts a file no test imports.
int uncovered(int n) {
  var total = 0;
  for (var i = 0; i < n; i++) {
    if (i.isEven) {
      total += i;
    } else {
      total -= 1;
    }
  }
  if (total < 0) {
    total = 0;
  }
  return total;
}
