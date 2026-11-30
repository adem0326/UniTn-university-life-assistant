import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/auth/data/auth_service.dart';
import 'package:uni_tn/features/auth/presentation/pages/forgot_password_page.dart';

class _FakePasswordResetService implements PasswordResetService {
  final List<String> emails = [];
  String? error;

  @override
  Future<String?> resetPassword({required String email}) async {
    emails.add(email);
    return error;
  }
}

void main() {
  testWidgets('validates the email before calling the service', (tester) async {
    final service = _FakePasswordResetService();
    await tester.pumpWidget(
      MaterialApp(home: ForgotPasswordPage(authService: service)),
    );

    await tester.tap(find.byKey(const Key('reset_password_button')));
    await tester.pumpAndSettle();

    expect(find.text('Enter your university email.'), findsOneWidget);
    expect(service.emails, isEmpty);
  });

  testWidgets('sends a reset link through the injected service', (
    tester,
  ) async {
    final service = _FakePasswordResetService();
    await tester.pumpWidget(
      MaterialApp(home: ForgotPasswordPage(authService: service)),
    );

    await tester.enterText(
      find.byKey(const Key('reset_email_field')),
      '  student@university.edu  ',
    );
    await tester.tap(find.byKey(const Key('reset_password_button')));
    await tester.pumpAndSettle();

    expect(service.emails, ['student@university.edu']);
    expect(
      find.text('Reset link sent to student@university.edu'),
      findsOneWidget,
    );
    expect(
      find.text('Password reset link sent to student@university.edu.'),
      findsOneWidget,
    );
  });

  testWidgets('shows service errors without claiming success', (tester) async {
    final service = _FakePasswordResetService()..error = 'User not found.';
    await tester.pumpWidget(
      MaterialApp(home: ForgotPasswordPage(authService: service)),
    );

    await tester.enterText(
      find.byKey(const Key('reset_email_field')),
      'missing@university.edu',
    );
    await tester.tap(find.byKey(const Key('reset_password_button')));
    await tester.pumpAndSettle();

    expect(service.emails, ['missing@university.edu']);
    expect(find.text('User not found.'), findsOneWidget);
    expect(find.byKey(const Key('reset_success_message')), findsNothing);
  });
}
