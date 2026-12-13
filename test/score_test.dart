import 'package:flutter_test/flutter_test.dart';
import 'package:mobilo/data/repositories/repositories.dart';

void main() {
  test('caution diminue et échéances augmentent avec le score', () {
    final low = ScoreRepository.cautionRule(10, 50000);
    final mid = ScoreRepository.cautionRule(65, 50000);
    final high = ScoreRepository.cautionRule(90, 50000);
    expect(low.amount, greaterThan(mid.amount));
    expect(mid.amount, greaterThan(high.amount));
    expect(low.installments, 1);
    expect(high.installments, 3);
  });

  test('numéro Mobile Money camerounais', () {
    expect(PaymentRepository.normalizePhone('655 12 34 56'), '655123456');
    expect(PaymentRepository.normalizePhone('+237655123456'), '655123456');
    expect(PaymentRepository.normalizePhone('12345'), isNull);
    expect(normalizeCameroonPhone('+237 655-123-456'), '655123456');
    expect(normalizeCameroonPhone('237123456789'), isNull);
  });
}
