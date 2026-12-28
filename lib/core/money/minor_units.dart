/// The largest amount in minor units that SQLite's 64-bit integers hold.
const maxMinorUnits = 9223372036854775807;

/// [maxMinorUnits] for comparing exact totals.
final maxMinorUnitsBig = BigInt.from(maxMinorUnits);
