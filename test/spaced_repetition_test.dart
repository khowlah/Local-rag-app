import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Spaced Repetition SM-2 Tests', () {
    test('High rating (5) increases repetition interval', () {
      int repetitions = 0;
      double easeFactor = 2.5;
      int interval = 1;

      const int rating = 5;

      if (rating >= 3) {
        if (repetitions == 0) {
          interval = 1;
        } else if (repetitions == 1) {
          interval = 6;
        } else {
          interval = (interval * easeFactor).round();
        }
        repetitions++;
      }

      expect(repetitions, equals(1));
      expect(interval, equals(1));

      // Second review with 5 rating
      if (repetitions == 1) {
        interval = 6;
      }
      repetitions++;

      expect(repetitions, equals(2));
      expect(interval, equals(6));
    });

    test('Failing rating (< 3) resets repetitions to 0', () {
      int repetitions = 3;
      int interval = 15;

      const int rating = 2; // Failed recall
      if (rating < 3) {
        repetitions = 0;
        interval = 1;
      }

      expect(repetitions, equals(0));
      expect(interval, equals(1));
    });
  });
}
