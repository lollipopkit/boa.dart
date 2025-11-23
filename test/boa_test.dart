import 'package:boa/boa.dart';
import 'package:test/test.dart';

void main() {
  test('evaluates JavaScript via Boa', () {
    final boa = BoaContext();
    addTearDown(boa.dispose);

    expect(boa.eval('1 + 2 * 3'), '7');
  });

  test('returns errors as BoaException', () {
    final boa = BoaContext();
    addTearDown(boa.dispose);

    expect(() => boa.eval('throw new Error("boom")'),
        throwsA(isA<BoaException>()));
  });
}
