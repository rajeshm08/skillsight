bool jsonDeepEqual(dynamic left, dynamic right) {
  if (left == null || right == null) {
    return left == right;
  }
  if (left is List && right is List) {
    if (left.length != right.length) {
      return false;
    }
    for (var index = 0; index < left.length; index++) {
      if (!jsonDeepEqual(left[index], right[index])) {
        return false;
      }
    }
    return true;
  }
  if (left is Map && right is Map) {
    if (left.length != right.length) {
      return false;
    }
    for (final key in left.keys) {
      if (!right.containsKey(key) ||
          !jsonDeepEqual(left[key], right[key])) {
        return false;
      }
    }
    return true;
  }
  return left == right;
}
