import 'package:flutter_test/flutter_test.dart';

int calculateAge(DateTime dob, DateTime referenceDate) {
  int age = referenceDate.year - dob.year;
  if (referenceDate.month < dob.month ||
      (referenceDate.month == dob.month && referenceDate.day < dob.day)) {
    age--;
  }
  return age;
}

bool isUnder18(DateTime dob, [DateTime? referenceDate]) {
  final ref = referenceDate ?? DateTime.now();
  return calculateAge(dob, ref) < 18;
}

void main() {
  group('Under-18 Date of Birth Validation', () {
    final refDate = DateTime(2026, 11, 21);

    test('Student exactly 18 today is accepted', () {
      final dob = DateTime(2008, 11, 21);
      expect(calculateAge(dob, refDate), 18);
      expect(isUnder18(dob, refDate), isFalse);
    });

    test('Student 18 years and 1 day old is accepted', () {
      final dob = DateTime(2008, 11, 20);
      expect(calculateAge(dob, refDate), 18);
      expect(isUnder18(dob, refDate), isFalse);
    });

    test('Student 17 years and 364 days old is refused (< 18)', () {
      final dob = DateTime(2008, 11, 22);
      expect(calculateAge(dob, refDate), 17);
      expect(isUnder18(dob, refDate), isTrue);
    });

    test('Student 16 years old is refused (< 18)', () {
      final dob = DateTime(2010, 5, 15);
      expect(calculateAge(dob, refDate), 16);
      expect(isUnder18(dob, refDate), isTrue);
    });

    test('Student 21 years old is accepted', () {
      final dob = DateTime(2005, 3, 10);
      expect(calculateAge(dob, refDate), 21);
      expect(isUnder18(dob, refDate), isFalse);
    });
  });
}
