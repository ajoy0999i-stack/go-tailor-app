import 'package:flutter_test/flutter_test.dart';
import 'package:go_tailor/core/bangla_utils.dart';
import 'package:go_tailor/core/defaults.dart';
import 'package:go_tailor/models/models.dart';

void main() {
  group('Bangla utilities', () {
    test('converts English and Bangla digits cleanly', () {
      expect(toBnDigits('01712-345678'), '০১৭১২-৩৪৫৬৭৮');
      expect(toEnDigits('০১৭১২-৩৪৫৬৭৮'), '01712-345678');
      expect(formatTaka(1500), '১,৫০০ ৳');
      expect(formatQty(2.5), '২.৫');
      expect(formatQty(3.0), '৩');
      expect(formatInch(42.0), '৪২');
      expect(formatInch(16.5), '১৬.৫');
    });

    test('normalizes Bangladesh phone numbers across scripts', () {
      expect(normalizePhone('+88 01712-345 678'), '01712345678');
      expect(normalizePhone('০১৭১২৩৪৫৬৭৮'), '01712345678');
      expect(normalizePhone('+8801811000000'), '01811000000');
    });

    test('parses Bangla voice measurements', () {
      final def = getMeasurementCategoryDef('jama');
      final parsed = parseVoiceMeasurements(
        'লম্বা ৪২ বুক ৩৮ কোমর ৩৪ হাতা ১৬.৫',
        def.keywordMap,
      );
      expect(parsed['length'], 42.0);
      expect(parsed['chest'], 38.0);
      expect(parsed['waist'], 34.0);
      expect(parsed['sleeve'], 16.5);
    });
  });

  group('Default catalog', () {
    test('contains all required tailoring, yardage, and retail items', () {
      final catalog = buildDefaultCatalog();
      final byTitle = {for (final item in catalog) item.title: item};

      // Tailoring Category 1
      expect(byTitle['কামিজ']?.unitPrice, 200);
      expect(byTitle['ডাবল পার্ট কামিজ']?.unitPrice, 300);
      expect(byTitle['প্যান্ট বা সালোয়ার']?.unitPrice, 150);
      expect(byTitle['ডাবল পার্ট থ্রিপিস']?.unitPrice, 600);
      expect(byTitle['নরমাল থ্রিপিস']?.unitPrice, 300);
      expect(byTitle['নরমাল পাইপিন থ্রিপিস']?.unitPrice, 400);
      expect(byTitle['কট পাইপিন থ্রিপিস']?.unitPrice, 600);
      expect(byTitle['প্যান্ট বা প্লাজো কাটিং থ্রিপিস']?.unitPrice, 500);

      // Tailoring Category 2
      expect(byTitle['নরমাল ব্লাউজ']?.unitPrice, 300);
      expect(byTitle['ডিজাইনার ডাবল পার্ট ব্লাউজ']?.unitPrice, 600);

      // Tailoring Category 3
      expect(byTitle['পেটিকোট / সায়া']?.unitPrice, 200);
      expect(byTitle['মেক্সি']?.unitPrice, 300);
      expect(byTitle['স্কার্ট']?.unitPrice, 300);

      // Tailoring Category 4
      expect(byTitle['ফরমাল শার্ট']?.unitPrice, 500);
      expect(byTitle['ফরমাল প্যান্ট']?.unitPrice, 400);
      expect(byTitle['টপস ও প্যান্ট একসাথে']?.unitPrice, 600);
      expect(byTitle['বোরকা বা আবায়া']?.unitPrice, 500);

      // Yardage fabrics (0.5 step)
      expect(byTitle['সুতি']?.unitPrice, 150);
      expect(byTitle['সুতি']?.step, 0.5);
      expect(byTitle['জর্জেট']?.unitPrice, 150);
      expect(byTitle['সিল্ক']?.unitPrice, 150);
      expect(byTitle['বাটিক ও জয়পুরী']?.unitPrice, 600);
      expect(byTitle['চিকেন ও এমব্রয়ডারি']?.unitPrice, 800);
      expect(byTitle['কাতান ও টিস্যু']?.unitPrice, 1000);
      expect(byTitle['লিলেন ও নেট']?.unitPrice, 150);

      // Ready retail items
      expect(byTitle.containsKey('থ্রি-পিস'), isTrue);
      expect(byTitle.containsKey('চাদর'), isTrue);
      expect(byTitle.containsKey('বোরকা'), isTrue);
      expect(byTitle.containsKey('বাটিক আইটেম'), isTrue);
      expect(byTitle.containsKey('ট্রাউজার / প্যান্ট'), isTrue);
    });
  });

  group('Model serialization', () {
    test('OrderRecord JSON and SQLite round-trip preserves fields', () {
      final now = DateTime(2026, 12, 25, 10, 30);
      final order = OrderRecord(
        id: 7,
        challanNo: 1005,
        customerName: 'রহিমা বেগম',
        customerPhone: '01712-345678',
        normalizedPhone: normalizePhone('01712-345678'),
        orderDate: now,
        deliveryDate: now.add(const Duration(days: 3)),
        items: const [
          OrderItem(
            presetId: 'fabric_cotton',
            title: 'সুতি',
            category: 'retail',
            unitPrice: 150,
            quantity: 2.5,
            unitLabel: 'গজ',
            step: 0.5,
          ),
        ],
        measurements: const [
          GarmentMeasurement(
            category: 'jama',
            values: {'length': 42.0, 'chest': 38.5},
            styleTags: ['গোল গলা', 'পাইপিন'],
            note: 'লুস ফিট',
          ),
        ],
        totalAmount: 375,
        advanceAmount: 200,
        dueAmount: 175,
        status: OrderStatus.ready,
        note: 'জরুরি',
      );

      final fromJson = OrderRecord.fromJson(order.toJson());
      expect(fromJson.challanNo, 1005);
      expect(fromJson.status, OrderStatus.ready);
      expect(fromJson.items.first.lineTotal, 375);
      expect(fromJson.measurements.first.values['chest'], 38.5);

      final fromDb = OrderRecord.fromDbMap(order.toDbMap());
      expect(fromDb.normalizedPhone, '01712345678');
      expect(fromDb.dueAmount, 175);
      expect(fromDb.measurements.first.styleTags, contains('পাইপিন'));
    });
  });
}
