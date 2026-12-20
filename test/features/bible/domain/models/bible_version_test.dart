import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/features/bible/domain/models/bible_version.dart';

void main() {
  group('BibleVersion', () {
    test('creates a KJV version correctly', () {
      const version = BibleVersion(
        id: 1,
        code: 'KJV',
        name: 'King James Version',
        language: 'en',
        isDefault: true,
      );

      expect(version.id, 1);
      expect(version.code, 'KJV');
      expect(version.name, 'King James Version');
      expect(version.language, 'en');
      expect(version.isDefault, isTrue);
    });

    test('creates a Swahili version correctly', () {
      const version = BibleVersion(
        id: 2,
        code: 'SWA',
        name: 'Swahili Bible',
        language: 'sw',
        isDefault: false,
      );

      expect(version.id, 2);
      expect(version.code, 'SWA');
      expect(version.name, 'Swahili Bible');
      expect(version.language, 'sw');
      expect(version.isDefault, isFalse);
    });

    test('supports value equality', () {
      const first = BibleVersion(
        id: 1,
        code: 'KJV',
        name: 'King James Version',
        language: 'en',
        isDefault: true,
      );

      const second = BibleVersion(
        id: 1,
        code: 'KJV',
        name: 'King James Version',
        language: 'en',
        isDefault: true,
      );

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
    });

    test('toString contains useful information', () {
      const version = BibleVersion(
        id: 1,
        code: 'KJV',
        name: 'King James Version',
        language: 'en',
        isDefault: true,
      );

      expect(version.toString(), contains('KJV'));
      expect(version.toString(), contains('King James Version'));
    });
  });
}
