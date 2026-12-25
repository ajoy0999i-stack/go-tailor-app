import '../models/models.dart';

/// Quick yardage selection chips for fabric sales (`প্রতি গজ`).
const List<double> kYardageQuickChips = [
  1.0,
  1.5,
  2.0,
  2.5,
  3.0,
  3.5,
  4.0,
  5.0,
];

/// Definition of each garment measurement category (`jama`, `blouse`, `salwar`, `petticoat`, `burka`).
class MeasurementFieldDef {
  const MeasurementFieldDef({
    required this.key,
    required this.label,
    required this.keywords,
  });

  final String key;
  final String label;
  final List<String> keywords;
}

class MeasurementCategoryDef {
  const MeasurementCategoryDef({
    required this.code,
    required this.title,
    required this.fields,
    required this.styleTags,
  });

  final String code;
  final String title;
  final List<MeasurementFieldDef> fields;
  final List<String> styleTags;

  Map<String, List<String>> get keywordMap => {
        for (final f in fields) f.key: f.keywords,
      };
}

const List<MeasurementCategoryDef> kMeasurementCategories = [
  MeasurementCategoryDef(
    code: 'jama',
    title: 'জামা / কামিজ',
    fields: [
      MeasurementFieldDef(
        key: 'length',
        label: 'লম্বা',
        keywords: ['লম্বা', 'ঝুল', 'length', 'lomba'],
      ),
      MeasurementFieldDef(
        key: 'chest',
        label: 'বুক / বডি',
        keywords: ['বুক', 'বডি', 'chest', 'body', 'buk'],
      ),
      MeasurementFieldDef(
        key: 'waist',
        label: 'কোমর',
        keywords: ['কোমর', 'কমর', 'waist', 'komor'],
      ),
      MeasurementFieldDef(
        key: 'hip',
        label: 'হিপ',
        keywords: ['হিপ', 'hip'],
      ),
      MeasurementFieldDef(
        key: 'shoulder',
        label: 'পুট / কাঁধ',
        keywords: ['পুট', 'কাঁধ', 'কান্ধ', 'shoulder', 'put'],
      ),
      MeasurementFieldDef(
        key: 'sleeve',
        label: 'হাতা লম্বা',
        keywords: ['হাতা', 'sleeve', 'hata'],
      ),
      MeasurementFieldDef(
        key: 'cuff',
        label: 'হাতার মুহুরি',
        keywords: ['মুহুরি', 'মোহুরি', 'cuff', 'muhuri'],
      ),
      MeasurementFieldDef(
        key: 'armhole',
        label: 'বগল',
        keywords: ['বগল', 'আর্মহোল', 'armhole', 'bogol'],
      ),
      MeasurementFieldDef(
        key: 'frontNeck',
        label: 'সামনের গলা',
        keywords: ['সামনে', 'সামনের', 'front'],
      ),
      MeasurementFieldDef(
        key: 'backNeck',
        label: 'পিছনের গলা',
        keywords: ['পিছনে', 'পিছনের', 'back'],
      ),
      MeasurementFieldDef(
        key: 'gher',
        label: 'ঘের / নিচ',
        keywords: ['ঘের', 'নিচ', 'gher'],
      ),
    ],
    styleTags: [
      'গোল গলা',
      'ভি গলা',
      'বোট নেক',
      'কলার',
      'পাইপিন',
      'চেইন',
      'লুস ফিটিং',
      'টাইট ফিটিং',
      'সাইড ফাড়া',
      'অ্যাস্টর / লাইনিং',
    ],
  ),
  MeasurementCategoryDef(
    code: 'blouse',
    title: 'ব্লাউজ',
    fields: [
      MeasurementFieldDef(
        key: 'length',
        label: 'লম্বা',
        keywords: ['লম্বা', 'ঝুল', 'length'],
      ),
      MeasurementFieldDef(
        key: 'chest',
        label: 'বুক',
        keywords: ['বুক', 'বডি', 'chest'],
      ),
      MeasurementFieldDef(
        key: 'waist',
        label: 'কোমর',
        keywords: ['কোমর', 'কমর', 'waist'],
      ),
      MeasurementFieldDef(
        key: 'shoulder',
        label: 'পুট / কাঁধ',
        keywords: ['পুট', 'কাঁধ', 'shoulder'],
      ),
      MeasurementFieldDef(
        key: 'sleeve',
        label: 'হাতা',
        keywords: ['হাতা', 'sleeve'],
      ),
      MeasurementFieldDef(
        key: 'cuff',
        label: 'হাতার মুহুরি',
        keywords: ['মুহুরি', 'cuff'],
      ),
      MeasurementFieldDef(
        key: 'frontNeck',
        label: 'সামনের গলা',
        keywords: ['সামনে', 'সামনের', 'front'],
      ),
      MeasurementFieldDef(
        key: 'backNeck',
        label: 'পিছনের গলা',
        keywords: ['পিছনে', 'পিছনের', 'back'],
      ),
      MeasurementFieldDef(
        key: 'point',
        label: 'পয়েন্ট',
        keywords: ['পয়েন্ট', 'পয়েন্ট', 'point'],
      ),
    ],
    styleTags: [
      'সামনে হুক',
      'পিছনে হুক',
      'সাইড চেইন',
      'প্যাড সহ',
      'ডাবল পার্ট',
      'ফিতা / ডোরি',
      'পাইপিন',
      'গোল গলা',
      'ডিপ গলা',
    ],
  ),
  MeasurementCategoryDef(
    code: 'salwar',
    title: 'সালোয়ার / প্যান্ট',
    fields: [
      MeasurementFieldDef(
        key: 'length',
        label: 'লম্বা',
        keywords: ['লম্বা', 'ঝুল', 'length'],
      ),
      MeasurementFieldDef(
        key: 'waist',
        label: 'কোমর',
        keywords: ['কোমর', 'কমর', 'waist'],
      ),
      MeasurementFieldDef(
        key: 'hip',
        label: 'হিপ',
        keywords: ['হিপ', 'hip'],
      ),
      MeasurementFieldDef(
        key: 'high',
        label: 'হাই',
        keywords: ['হাই', 'high', 'rise'],
      ),
      MeasurementFieldDef(
        key: 'thigh',
        label: 'রান / থাই',
        keywords: ['রান', 'থাই', 'thigh'],
      ),
      MeasurementFieldDef(
        key: 'bottom',
        label: 'মুহুরি / পা',
        keywords: ['মুহুরি', 'পা', 'মোহুরি', 'bottom'],
      ),
    ],
    styleTags: [
      'নরমাল সালোয়ার',
      'প্যান্ট কাটিং',
      'প্লাজো',
      'চাপা',
      'ইলাস্টিক',
      'হাফ বেল্ট',
      'পকেট',
      'বক্রম / কলার',
    ],
  ),
  MeasurementCategoryDef(
    code: 'petticoat',
    title: 'পেটিকোট / স্কার্ট',
    fields: [
      MeasurementFieldDef(
        key: 'length',
        label: 'লম্বা',
        keywords: ['লম্বা', 'ঝুল', 'length'],
      ),
      MeasurementFieldDef(
        key: 'waist',
        label: 'কোমর',
        keywords: ['কোমর', 'কমর', 'waist'],
      ),
      MeasurementFieldDef(
        key: 'hip',
        label: 'হিপ',
        keywords: ['হিপ', 'hip'],
      ),
      MeasurementFieldDef(
        key: 'gher',
        label: 'ঘের',
        keywords: ['ঘের', 'gher'],
      ),
    ],
    styleTags: [
      '৬ ছাট',
      '৪ ছাট',
      'রাবার / ইলাস্টিক',
      'ফিতা',
      'বেশি ঘের',
      'নরমাল ঘের',
    ],
  ),
  MeasurementCategoryDef(
    code: 'burka',
    title: 'বোরকা / আবায়া',
    fields: [
      MeasurementFieldDef(
        key: 'length',
        label: 'লম্বা',
        keywords: ['লম্বা', 'ঝুল', 'length'],
      ),
      MeasurementFieldDef(
        key: 'chest',
        label: 'বুক',
        keywords: ['বুক', 'বডি', 'chest'],
      ),
      MeasurementFieldDef(
        key: 'waist',
        label: 'কোমর',
        keywords: ['কোমর', 'কমর', 'waist'],
      ),
      MeasurementFieldDef(
        key: 'shoulder',
        label: 'পুট / কাঁধ',
        keywords: ['পুট', 'কাঁধ', 'shoulder'],
      ),
      MeasurementFieldDef(
        key: 'sleeve',
        label: 'হাতা',
        keywords: ['হাতা', 'sleeve'],
      ),
      MeasurementFieldDef(
        key: 'cuff',
        label: 'হাতার মুহুরি',
        keywords: ['মুহুরি', 'cuff'],
      ),
      MeasurementFieldDef(
        key: 'gher',
        label: 'ঘের',
        keywords: ['ঘের', 'gher'],
      ),
    ],
    styleTags: [
      'সামনে বোতাম',
      'চেইন',
      'কোমরে বেল্ট',
      'হাতা ইলাস্টিক',
      'বেল হাতা',
      'লুস ফিট',
      'আবায়া কাট',
      'হিজাব সহ',
    ],
  ),
];

MeasurementCategoryDef getMeasurementCategoryDef(String code) {
  return kMeasurementCategories.firstWhere(
    (c) => c.code == code,
    orElse: () => kMeasurementCategories.first,
  );
}

/// Complete default master rate list matching all exact categories & prices requested.
List<CatalogItem> buildDefaultCatalog() => const [
      // Tab 1 — Category 1: সালোয়ার কামিজ সেলাইয়ের দাম
      CatalogItem(
        id: 'tailor_kamiz',
        title: 'কামিজ',
        category: 'tailoring',
        groupId: 'salwar_kamiz',
        groupTitle: 'সালোয়ার কামিজ সেলাইয়ের দাম',
        unitPrice: 200,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'tailor_double_part_kamiz',
        title: 'ডাবল পার্ট কামিজ',
        category: 'tailoring',
        groupId: 'salwar_kamiz',
        groupTitle: 'সালোয়ার কামিজ সেলাইয়ের দাম',
        unitPrice: 300,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'tailor_pant_salwar',
        title: 'প্যান্ট বা সালোয়ার',
        category: 'tailoring',
        groupId: 'salwar_kamiz',
        groupTitle: 'সালোয়ার কামিজ সেলাইয়ের দাম',
        unitPrice: 150,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'tailor_double_part_threepiece',
        title: 'ডাবল পার্ট থ্রিপিস',
        category: 'tailoring',
        groupId: 'salwar_kamiz',
        groupTitle: 'সালোয়ার কামিজ সেলাইয়ের দাম',
        unitPrice: 600,
        unitLabel: 'সেট',
      ),
      CatalogItem(
        id: 'tailor_normal_threepiece',
        title: 'নরমাল থ্রিপিস',
        category: 'tailoring',
        groupId: 'salwar_kamiz',
        groupTitle: 'সালোয়ার কামিজ সেলাইয়ের দাম',
        unitPrice: 300,
        unitLabel: 'সেট',
      ),
      CatalogItem(
        id: 'tailor_normal_pipin_threepiece',
        title: 'নরমাল পাইপিন থ্রিপিস',
        category: 'tailoring',
        groupId: 'salwar_kamiz',
        groupTitle: 'সালোয়ার কামিজ সেলাইয়ের দাম',
        unitPrice: 400,
        unitLabel: 'সেট',
      ),
      CatalogItem(
        id: 'tailor_cot_pipin_threepiece',
        title: 'কট পাইপিন থ্রিপিস',
        category: 'tailoring',
        groupId: 'salwar_kamiz',
        groupTitle: 'সালোয়ার কামিজ সেলাইয়ের দাম',
        unitPrice: 600,
        unitLabel: 'সেট',
      ),
      CatalogItem(
        id: 'tailor_pant_plazo_threepiece',
        title: 'প্যান্ট বা প্লাজো কাটিং থ্রিপিস',
        category: 'tailoring',
        groupId: 'salwar_kamiz',
        groupTitle: 'সালোয়ার কামিজ সেলাইয়ের দাম',
        unitPrice: 500,
        unitLabel: 'সেট',
      ),

      // Tab 1 — Category 2: ব্লাউজ সেলাইয়ের দাম
      CatalogItem(
        id: 'tailor_normal_blouse',
        title: 'নরমাল ব্লাউজ',
        category: 'tailoring',
        groupId: 'blouse',
        groupTitle: 'ব্লাউজ সেলাইয়ের দাম',
        unitPrice: 300,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'tailor_designer_double_blouse',
        title: 'ডিজাইনার ডাবল পার্ট ব্লাউজ',
        category: 'tailoring',
        groupId: 'blouse',
        groupTitle: 'ব্লাউজ সেলাইয়ের দাম',
        unitPrice: 600,
        unitLabel: 'টি',
      ),

      // Tab 1 — Category 3: পেটিকোট ও স্কার্ট সেলাই
      CatalogItem(
        id: 'tailor_petticoat',
        title: 'পেটিকোট / সায়া',
        category: 'tailoring',
        groupId: 'petticoat_skirt',
        groupTitle: 'পেটিকোট ও স্কার্ট সেলাই',
        unitPrice: 200,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'tailor_maxi',
        title: 'মেক্সি',
        category: 'tailoring',
        groupId: 'petticoat_skirt',
        groupTitle: 'পেটিকোট ও স্কার্ট সেলাই',
        unitPrice: 300,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'tailor_skirt',
        title: 'স্কার্ট',
        category: 'tailoring',
        groupId: 'petticoat_skirt',
        groupTitle: 'পেটিকোট ও স্কার্ট সেলাই',
        unitPrice: 300,
        unitLabel: 'টি',
      ),

      // Tab 1 — Category 4: ফর্মাল ড্রেস সেলাই ও বোরকা
      CatalogItem(
        id: 'tailor_formal_shirt',
        title: 'ফরমাল শার্ট',
        category: 'tailoring',
        groupId: 'formal_burka',
        groupTitle: 'ফর্মাল ড্রেস সেলাই ও বোরকা',
        unitPrice: 500,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'tailor_formal_pant',
        title: 'ফরমাল প্যান্ট',
        category: 'tailoring',
        groupId: 'formal_burka',
        groupTitle: 'ফর্মাল ড্রেস সেলাই ও বোরকা',
        unitPrice: 400,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'tailor_tops_pant',
        title: 'টপস ও প্যান্ট একসাথে',
        category: 'tailoring',
        groupId: 'formal_burka',
        groupTitle: 'ফর্মাল ড্রেস সেলাই ও বোরকা',
        unitPrice: 600,
        unitLabel: 'সেট',
      ),
      CatalogItem(
        id: 'tailor_burka_abaya',
        title: 'বোরকা বা আবায়া',
        category: 'tailoring',
        groupId: 'formal_burka',
        groupTitle: 'ফর্মাল ড্রেস সেলাই ও বোরকা',
        unitPrice: 500,
        unitLabel: 'টি',
      ),

      // Tab 2 — Yardage Fabrics (প্রতি গজ, step 0.5)
      CatalogItem(
        id: 'fabric_cotton',
        title: 'সুতি',
        category: 'retail',
        groupId: 'yardage_fabric',
        groupTitle: 'গজ কাপড় (প্রতি গজ)',
        unitPrice: 150,
        unitLabel: 'গজ',
        step: 0.5,
        isYardage: true,
      ),
      CatalogItem(
        id: 'fabric_georgette',
        title: 'জর্জেট',
        category: 'retail',
        groupId: 'yardage_fabric',
        groupTitle: 'গজ কাপড় (প্রতি গজ)',
        unitPrice: 150,
        unitLabel: 'গজ',
        step: 0.5,
        isYardage: true,
      ),
      CatalogItem(
        id: 'fabric_silk',
        title: 'সিল্ক',
        category: 'retail',
        groupId: 'yardage_fabric',
        groupTitle: 'গজ কাপড় (প্রতি গজ)',
        unitPrice: 150,
        unitLabel: 'গজ',
        step: 0.5,
        isYardage: true,
      ),
      CatalogItem(
        id: 'fabric_batik_joypuri',
        title: 'বাটিক ও জয়পুরী',
        category: 'retail',
        groupId: 'yardage_fabric',
        groupTitle: 'গজ কাপড় (প্রতি গজ)',
        unitPrice: 600,
        unitLabel: 'গজ',
        step: 0.5,
        isYardage: true,
      ),
      CatalogItem(
        id: 'fabric_chicken_embroidery',
        title: 'চিকেন ও এমব্রয়ডারি',
        category: 'retail',
        groupId: 'yardage_fabric',
        groupTitle: 'গজ কাপড় (প্রতি গজ)',
        unitPrice: 800,
        unitLabel: 'গজ',
        step: 0.5,
        isYardage: true,
      ),
      CatalogItem(
        id: 'fabric_katan_tissue',
        title: 'কাতান ও টিস্যু',
        category: 'retail',
        groupId: 'yardage_fabric',
        groupTitle: 'গজ কাপড় (প্রতি গজ)',
        unitPrice: 1000,
        unitLabel: 'গজ',
        step: 0.5,
        isYardage: true,
      ),
      CatalogItem(
        id: 'fabric_linen_net',
        title: 'লিলেন ও নেট',
        category: 'retail',
        groupId: 'yardage_fabric',
        groupTitle: 'গজ কাপড় (প্রতি গজ)',
        unitPrice: 150,
        unitLabel: 'গজ',
        step: 0.5,
        isYardage: true,
      ),

      // Tab 2 — Ready Retail & Wholesale Items
      CatalogItem(
        id: 'retail_threepiece',
        title: 'থ্রি-পিস',
        category: 'retail',
        groupId: 'ready_retail',
        groupTitle: 'রেডিমেড ও পাইকারি বিক্রি',
        unitPrice: 1200,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'retail_chador',
        title: 'চাদর',
        category: 'retail',
        groupId: 'ready_retail',
        groupTitle: 'রেডিমেড ও পাইকারি বিক্রি',
        unitPrice: 700,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'retail_burka',
        title: 'বোরকা',
        category: 'retail',
        groupId: 'ready_retail',
        groupTitle: 'রেডিমেড ও পাইকারি বিক্রি',
        unitPrice: 1500,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'retail_batik_item',
        title: 'বাটিক আইটেম',
        category: 'retail',
        groupId: 'ready_retail',
        groupTitle: 'রেডিমেড ও পাইকারি বিক্রি',
        unitPrice: 900,
        unitLabel: 'টি',
      ),
      CatalogItem(
        id: 'retail_trouser_pant',
        title: 'ট্রাউজার / প্যান্ট',
        category: 'retail',
        groupId: 'ready_retail',
        groupTitle: 'রেডিমেড ও পাইকারি বিক্রি',
        unitPrice: 450,
        unitLabel: 'টি',
      ),
    ];

const Map<String, String> kCatalogGroupTitles = {
  'salwar_kamiz': 'সালোয়ার কামিজ সেলাইয়ের দাম',
  'blouse': 'ব্লাউজ সেলাইয়ের দাম',
  'petticoat_skirt': 'পেটিকোট ও স্কার্ট সেলাই',
  'formal_burka': 'ফর্মাল ড্রেস সেলাই ও বোরকা',
  'yardage_fabric': 'গজ কাপড় (প্রতি গজ)',
  'ready_retail': 'রেডিমেড ও পাইকারি বিক্রি',
};
