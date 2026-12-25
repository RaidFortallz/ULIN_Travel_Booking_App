import 'dart:math';

String newIdempotencyKey() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final random = Random.secure();

  return List.generate(28, (_) => chars[random.nextInt(chars.length)]).join();
}
