import 'package:agile_knowledge/features/auth/domain/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('usuário não é administrador por padrão', () {
    const user = AppUser(
      id: 'user-id',
      name: 'Pessoa Usuária',
      email: 'user@example.com',
      isEmailConfirmed: true,
    );

    expect(user.isAdmin, isFalse);
  });

  test('papel administrativo é explícito no domínio', () {
    const user = AppUser(
      id: 'admin-id',
      name: 'Pessoa Administradora',
      email: 'admin@example.com',
      isEmailConfirmed: true,
      isAdmin: true,
    );

    expect(user.isAdmin, isTrue);
  });
}
