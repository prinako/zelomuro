/// Marker wrapper ensuring synthetic prototype data is never confused
/// with real device measurements.
class Simulated<T> {
  const Simulated(this.value);

  final T value;
}
