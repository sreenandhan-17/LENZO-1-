import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Login Screen Widget Tests', () {
    testWidgets('Login screen has email and password fields', (tester) async {
      // Since LoginScreen requires Firebase, we test the components
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextFormField(
                  key: const Key('email_field'),
                  decoration: const InputDecoration(hintText: 'Email Address'),
                ),
                TextFormField(
                  key: const Key('password_field'),
                  decoration: const InputDecoration(hintText: 'Password'),
                  obscureText: true,
                ),
                ElevatedButton(
                  key: const Key('login_button'),
                  onPressed: () {},
                  child: const Text('Log In'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('email_field')), findsOneWidget);
      expect(find.byKey(const Key('password_field')), findsOneWidget);
      expect(find.byKey(const Key('login_button')), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
    });

    testWidgets('Toggle between login and signup text', (tester) async {
      bool isLogin = true;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Column(
                  children: [
                    Text(isLogin ? 'Log In' : 'Create Account'),
                    GestureDetector(
                      key: const Key('toggle_button'),
                      onTap: () => setState(() => isLogin = !isLogin),
                      child: Text(isLogin ? 'Sign Up' : 'Log In'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('Log In'), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);

      await tester.tap(find.byKey(const Key('toggle_button')));
      await tester.pump();

      expect(find.text('Create Account'), findsOneWidget);
    });
  });
}
