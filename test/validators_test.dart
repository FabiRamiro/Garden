import 'package:flutter_test/flutter_test.dart';
import 'package:huertos_urbanos/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('acepta un correo con formato válido', () {
      expect(Validators.email('persona@ejemplo.com'), isNull);
    });

    test('rechaza un correo sin dominio', () {
      expect(Validators.email('persona@'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('acepta una contraseña de seis o más caracteres', () {
      expect(Validators.password('123456'), isNull);
    });

    test('rechaza una contraseña corta', () {
      expect(Validators.password('12345'), isNotNull);
    });
  });

  group('Validators.username', () {
    test('acepta letras, números y guion bajo', () {
      expect(Validators.username('fabi_2026'), isNull);
    });

    test('rechaza espacios y caracteres especiales', () {
      expect(Validators.username('fabi ramiro!'), isNotNull);
    });
  });
}
