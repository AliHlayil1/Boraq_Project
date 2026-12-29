/// [part] of [whole] as a whole percentage, and 0 of nothing.
int percentOf(int part, int whole) =>
    whole == 0 ? 0 : (part * 100 / whole).round();
