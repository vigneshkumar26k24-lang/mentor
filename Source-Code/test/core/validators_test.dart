import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('required rejects null, empty, and whitespace strings', () {
      expect(Validators.required(null), isNotNull);
      expect(Validators.required(''), isNotNull);
      expect(Validators.required('   '), isNotNull);
      expect(Validators.required('Mentorio'), isNull);
    });

    test('email validates standard addresses', () {
      expect(Validators.email('invalid'), isNotNull);
      expect(Validators.email('user@'), isNotNull);
      expect(Validators.email('alex@mentorio.example'), isNull);
    });

    test('minLength enforces trimmed length', () {
      expect(Validators.minLength(' ab ', 3), isNotNull);
      expect(Validators.minLength('abc', 3), isNull);
    });

    test('password requires non-empty values of at least 6 characters', () {
      expect(Validators.password(null), 'Password is required.');
      expect(Validators.password(''), 'Password is required.');
      expect(Validators.password('12345'), 'Password must be at least 6 characters.');
      expect(Validators.password('abcdef'), isNull);
    });

    test('phone accepts formatted 7-15 digit numbers and rejects invalid ones',
        () {
      expect(Validators.phone(''), 'Phone number is required.');
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('abc-def-ghij'), isNotNull);
      expect(Validators.phone('+1 (555) 010-2030'), isNull);
      expect(Validators.phone('9876543210'), isNull);
    });
  });

  group('DateFormatter', () {
    test('formats date and 12-hour time consistently', () {
      final date = DateTime(2026, 4, 15, 14, 5);
      expect(DateFormatter.shortDate(date), 'Apr 15, 2026');
      expect(DateFormatter.time12Hour(date), '2:05 PM');
      expect(DateFormatter.dateAndTime(date), 'Apr 15, 2026 • 2:05 PM');
    });
  });
}
