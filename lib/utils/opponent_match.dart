/// A placeholder like "Opponent" must not match everybody on reconnect.
bool matchesOpponent(String? target, String discovered,
    {required bool isPlaceholder}) {
  return target == null || isPlaceholder || target == discovered;
}
