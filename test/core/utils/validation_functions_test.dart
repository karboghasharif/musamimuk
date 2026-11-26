import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/utils/validation_functions.dart';

void main() {
  group('isValidEmail', () {
    test('accepts common emails', () {
      expect(isValidEmail('user@example.com', isRequired: true), isTrue);
      expect(isValidEmail('a.b+c@mail.co', isRequired: true), isTrue);
    });

    test('rejects invalid emails when required', () {
      expect(isValidEmail('', isRequired: true), isFalse);
      expect(isValidEmail('not-an-email', isRequired: true), isFalse);
      expect(isValidEmail('a@b', isRequired: true), isFalse);
    });

    test('allows empty when not required', () {
      expect(isValidEmail(null), isTrue);
      expect(isValidEmail(''), isTrue);
    });
  });

  group('isValidPassword / classifyPasswordStrength', () {
    test('strong password meets all rules', () {
      expect(isValidPassword('Abcd123!', isRequired: true), isTrue);
      expect(classifyPasswordStrength('Abcd123!'), PasswordStrengthLevel.strong);
    });

    test('classifies empty, short, and weak', () {
      expect(classifyPasswordStrength(''), PasswordStrengthLevel.empty);
      expect(classifyPasswordStrength('Ab1!'), PasswordStrengthLevel.tooShort);
      expect(classifyPasswordStrength('abcdefgh'), PasswordStrengthLevel.weak);
      expect(classifyPasswordStrength('ABCDEFGH1'), PasswordStrengthLevel.weak);
    });
  });

  group('isValidPhoneNumber', () {
    test('accepts saudi-style mobiles', () {
      expect(isValidPhoneNumber('0550328391', isRequired: true), isTrue);
      expect(isValidPhoneNumber('+966 55 032 8391', isRequired: true), isTrue);
    });

    test('rejects too short / letters', () {
      expect(isValidPhoneNumber('123', isRequired: true), isFalse);
      expect(isValidPhoneNumber('abc', isRequired: true), isFalse);
    });
  });

  group('isValidEmailOrPhone', () {
    test('accepts either form', () {
      expect(isValidEmailOrPhone('user@x.com'), isTrue);
      expect(isValidEmailOrPhone('0550328391'), isTrue);
      expect(isValidEmailOrPhone('nope'), isFalse);
    });
  });

  group('isText', () {
    test('letters only', () {
      expect(isText('Fahad', isRequired: true), isTrue);
      expect(isText('Fahad1', isRequired: true), isFalse);
    });
  });
}
