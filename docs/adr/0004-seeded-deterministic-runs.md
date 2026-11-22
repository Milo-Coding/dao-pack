# Every Run is seeded and every battle is deterministic

A Run has a single seed that drives shop rolls, enemy picks, Boon offers and tie-breaks, and the battle engine is a pure function of Backpack, enemy and seed. Without this, bugs cannot be reproduced and simulator results cannot be trusted for balance. It forbids casually using the system random number generator or wall-clock time inside `GameCore`, which is the main way to break it later.
