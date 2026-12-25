import 'dart:convert';
import '../core/bangla_utils.dart';

/// Order lifecycle status with exact Bangla labels requested.
enum OrderStatus {
  pending('pending', 'চলমান'),
  ready('ready', 'রেডি'),
  delivered('delivered', 'ডেলিভারি');

  const OrderStatus(this.code, this.labelBn);

  final String code;
  final String labelBn;

  static OrderStatus fromCode(String? code) {
    for (final s in OrderStatus.values) {
      if (s.code == code) return s;
    }
    return OrderStatus.pending;
  }
}

/// Line item inside an order (tailoring service, yardage fabric, retail, urgent fee, custom).
class OrderItem {
  const OrderItem({
    required this.presetId,
    required this.title,
    required this.category,
    required this.unitPrice,
    required this.quantity,
    required this.unitLabel,
    this.step = 1.0,
  });

  final String presetId;
  final String title;
  final String category; // 'tailoring' or 'retail'
  final double unitPrice;
  final double quantity;
  final String unitLabel;
  final double step; // 0.5 for yardage fabrics, 1.0 for pieces

  double get lineTotal => unitPrice * quantity;

  OrderItem copyWith({
    String? presetId,
    String? title,
    String? category,
    double? unitPrice,
    double? quantity,
    String? unitLabel,
    double? step,
  }) {
    return OrderItem(
      presetId: presetId ?? this.presetId,
      title: title ?? this.title,
      category: category ?? this.category,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      unitLabel: unitLabel ?? this.unitLabel,
      step: step ?? this.step,
    );
  }

  Map<String, dynamic> toJson() => {
        'presetId': presetId,
        'title': title,
        'category': category,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'unitLabel': unitLabel,
        'step': step,
      };

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        presetId: (json['presetId'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        category: (json['category'] ?? 'tailoring').toString(),
        unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
        quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
        unitLabel: (json['unitLabel'] ?? 'টি').toString(),
        step: (json['step'] as num?)?.toDouble() ?? 1.0,
      );
}

/// Garment measurement supporting 5 categories: jama, blouse, salwar, petticoat, burka.
class GarmentMeasurement {
  const GarmentMeasurement({
    required this.category,
    required this.values,
    this.styleTags = const [],
    this.note = '',
  });

  final String category; // jama, blouse, salwar, petticoat, burka
  final Map<String, double> values; // field key -> inch value
  final List<String> styleTags;
  final String note;

  bool get hasAnyData =>
      values.values.any((v) => v > 0) ||
      styleTags.isNotEmpty ||
      note.trim().isNotEmpty;

  GarmentMeasurement copyWith({
    String? category,
    Map<String, double>? values,
    List<String>? styleTags,
    String? note,
  }) {
    return GarmentMeasurement(
      category: category ?? this.category,
      values: values ?? Map<String, double>.from(this.values),
      styleTags: styleTags ?? List<String>.from(this.styleTags),
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'category': category,
        'values': values,
        'styleTags': styleTags,
        'note': note,
      };

  factory GarmentMeasurement.fromJson(Map<String, dynamic> json) {
    final rawValues = json['values'];
    final parsedValues = <String, double>{};
    if (rawValues is Map) {
      rawValues.forEach((k, v) {
        final d = (v as num?)?.toDouble();
        if (d != null && d > 0) {
          parsedValues[k.toString()] = d;
        }
      });
    }
    final rawTags = json['styleTags'];
    final parsedTags = rawTags is List
        ? rawTags.map((e) => e.toString()).toList()
        : <String>[];
    return GarmentMeasurement(
      category: (json['category'] ?? 'jama').toString(),
      values: parsedValues,
      styleTags: parsedTags,
      note: (json['note'] ?? '').toString(),
    );
  }
}

/// Persisted order/challan record matching the required schema.
class OrderRecord {
  const OrderRecord({
    this.id,
    required this.challanNo,
    required this.customerName,
    required this.customerPhone,
    required this.normalizedPhone,
    required this.orderDate,
    required this.deliveryDate,
    required this.items,
    required this.measurements,
    required this.totalAmount,
    required this.advanceAmount,
    required this.dueAmount,
    required this.status,
    this.note = '',
  });

  final int? id;
  final int challanNo;
  final String customerName;
  final String customerPhone;
  final String normalizedPhone;
  final DateTime orderDate;
  final DateTime deliveryDate;
  final List<OrderItem> items;
  final List<GarmentMeasurement> measurements;
  final double totalAmount;
  final double advanceAmount;
  final double dueAmount;
  final OrderStatus status;
  final String note;

  bool get hasDue => dueAmount > 0.01;

  bool get isTodayOrder => isSameDay(orderDate, DateTime.now());

  bool get isTodayDelivery =>
      isSameDay(deliveryDate, DateTime.now()) && status != OrderStatus.delivered;

  OrderRecord copyWith({
    int? id,
    int? challanNo,
    String? customerName,
    String? customerPhone,
    String? normalizedPhone,
    DateTime? orderDate,
    DateTime? deliveryDate,
    List<OrderItem>? items,
    List<GarmentMeasurement>? measurements,
    double? totalAmount,
    double? advanceAmount,
    double? dueAmount,
    OrderStatus? status,
    String? note,
  }) {
    final nextPhone = customerPhone ?? this.customerPhone;
    return OrderRecord(
      id: id ?? this.id,
      challanNo: challanNo ?? this.challanNo,
      customerName: customerName ?? this.customerName,
      customerPhone: nextPhone,
      normalizedPhone: normalizedPhone ?? normalizePhone(nextPhone),
      orderDate: orderDate ?? this.orderDate,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      items: items ?? this.items,
      measurements: measurements ?? this.measurements,
      totalAmount: totalAmount ?? this.totalAmount,
      advanceAmount: advanceAmount ?? this.advanceAmount,
      dueAmount: dueAmount ?? this.dueAmount,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'challanNo': challanNo,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'normalizedPhone': normalizedPhone,
        'orderDate': orderDate.toIso8601String(),
        'deliveryDate': deliveryDate.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
        'measurements': measurements.map((e) => e.toJson()).toList(),
        'totalAmount': totalAmount,
        'advanceAmount': advanceAmount,
        'dueAmount': dueAmount,
        'status': status.code,
        'note': note,
      };

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawMeasurements = json['measurements'];
    final phone = (json['customerPhone'] ?? '').toString();
    return OrderRecord(
      id: (json['id'] as num?)?.toInt(),
      challanNo: (json['challanNo'] as num?)?.toInt() ?? 1,
      customerName: (json['customerName'] ?? '').toString(),
      customerPhone: phone,
      normalizedPhone: (json['normalizedPhone'] ?? normalizePhone(phone)).toString(),
      orderDate: DateTime.tryParse((json['orderDate'] ?? '').toString()) ??
          DateTime.now(),
      deliveryDate:
          DateTime.tryParse((json['deliveryDate'] ?? '').toString()) ??
              DateTime.now().add(const Duration(days: 3)),
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <OrderItem>[],
      measurements: rawMeasurements is List
          ? rawMeasurements
              .whereType<Map>()
              .map((e) =>
                  GarmentMeasurement.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <GarmentMeasurement>[],
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      advanceAmount: (json['advanceAmount'] as num?)?.toDouble() ?? 0.0,
      dueAmount: (json['dueAmount'] as num?)?.toDouble() ?? 0.0,
      status: OrderStatus.fromCode(json['status']?.toString()),
      note: (json['note'] ?? '').toString(),
    );
  }

  /// SQLite row representation.
  Map<String, dynamic> toDbMap() => {
        if (id != null) 'id': id,
        'challan_no': challanNo,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'normalized_phone': normalizedPhone,
        'order_date': orderDate.toIso8601String(),
        'delivery_date': deliveryDate.toIso8601String(),
        'items_json': jsonEncode(items.map((e) => e.toJson()).toList()),
        'measurements_json':
            jsonEncode(measurements.map((e) => e.toJson()).toList()),
        'total_amount': totalAmount,
        'advance_amount': advanceAmount,
        'due_amount': dueAmount,
        'status': status.code,
        'note': note,
      };

  factory OrderRecord.fromDbMap(Map<String, dynamic> map) {
    final itemsDecoded = jsonDecode((map['items_json'] ?? '[]').toString());
    final measDecoded =
        jsonDecode((map['measurements_json'] ?? '[]').toString());
    final phone = (map['customer_phone'] ?? '').toString();
    return OrderRecord(
      id: (map['id'] as num?)?.toInt(),
      challanNo: (map['challan_no'] as num?)?.toInt() ?? 1,
      customerName: (map['customer_name'] ?? '').toString(),
      customerPhone: phone,
      normalizedPhone:
          (map['normalized_phone'] ?? normalizePhone(phone)).toString(),
      orderDate: DateTime.tryParse((map['order_date'] ?? '').toString()) ??
          DateTime.now(),
      deliveryDate: DateTime.tryParse((map['delivery_date'] ?? '').toString()) ??
          DateTime.now().add(const Duration(days: 3)),
      items: itemsDecoded is List
          ? itemsDecoded
              .whereType<Map>()
              .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <OrderItem>[],
      measurements: measDecoded is List
          ? measDecoded
              .whereType<Map>()
              .map((e) =>
                  GarmentMeasurement.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <GarmentMeasurement>[],
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0.0,
      advanceAmount: (map['advance_amount'] as num?)?.toDouble() ?? 0.0,
      dueAmount: (map['due_amount'] as num?)?.toDouble() ?? 0.0,
      status: OrderStatus.fromCode(map['status']?.toString()),
      note: (map['note'] ?? '').toString(),
    );
  }
}

/// Reusable customer profile storing latest measurements for মাপ খাতা & auto-fill.
class CustomerProfile {
  const CustomerProfile({
    required this.normalizedPhone,
    required this.phone,
    required this.name,
    required this.measurements,
    required this.updatedAt,
  });

  final String normalizedPhone;
  final String phone;
  final String name;
  final List<GarmentMeasurement> measurements;
  final DateTime updatedAt;

  CustomerProfile copyWith({
    String? normalizedPhone,
    String? phone,
    String? name,
    List<GarmentMeasurement>? measurements,
    DateTime? updatedAt,
  }) {
    return CustomerProfile(
      normalizedPhone: normalizedPhone ?? this.normalizedPhone,
      phone: phone ?? this.phone,
      name: name ?? this.name,
      measurements: measurements ?? this.measurements,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'normalizedPhone': normalizedPhone,
        'phone': phone,
        'name': name,
        'measurements': measurements.map((e) => e.toJson()).toList(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory CustomerProfile.fromJson(Map<String, dynamic> json) {
    final phone = (json['phone'] ?? '').toString();
    final rawMeas = json['measurements'];
    return CustomerProfile(
      normalizedPhone:
          (json['normalizedPhone'] ?? normalizePhone(phone)).toString(),
      phone: phone,
      name: (json['name'] ?? '').toString(),
      measurements: rawMeas is List
          ? rawMeas
              .whereType<Map>()
              .map((e) =>
                  GarmentMeasurement.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <GarmentMeasurement>[],
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toDbMap() => {
        'normalized_phone': normalizedPhone,
        'phone': phone,
        'name': name,
        'measurements_json':
            jsonEncode(measurements.map((e) => e.toJson()).toList()),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory CustomerProfile.fromDbMap(Map<String, dynamic> map) {
    final measDecoded =
        jsonDecode((map['measurements_json'] ?? '[]').toString());
    return CustomerProfile(
      normalizedPhone: (map['normalized_phone'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      measurements: measDecoded is List
          ? measDecoded
              .whereType<Map>()
              .map((e) =>
                  GarmentMeasurement.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <GarmentMeasurement>[],
      updatedAt: DateTime.tryParse((map['updated_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

/// Configurable rate list item (tailoring service, yardage fabric, or retail/wholesale).
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.title,
    required this.category,
    required this.groupId,
    required this.groupTitle,
    required this.unitPrice,
    required this.unitLabel,
    this.step = 1.0,
    this.isYardage = false,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String category; // 'tailoring' or 'retail'
  final String groupId;
  final String groupTitle;
  final double unitPrice;
  final String unitLabel;
  final double step;
  final bool isYardage;
  final bool isCustom;

  CatalogItem copyWith({
    String? id,
    String? title,
    String? category,
    String? groupId,
    String? groupTitle,
    double? unitPrice,
    String? unitLabel,
    double? step,
    bool? isYardage,
    bool? isCustom,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      groupId: groupId ?? this.groupId,
      groupTitle: groupTitle ?? this.groupTitle,
      unitPrice: unitPrice ?? this.unitPrice,
      unitLabel: unitLabel ?? this.unitLabel,
      step: step ?? this.step,
      isYardage: isYardage ?? this.isYardage,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'groupId': groupId,
        'groupTitle': groupTitle,
        'unitPrice': unitPrice,
        'unitLabel': unitLabel,
        'step': step,
        'isYardage': isYardage,
        'isCustom': isCustom,
      };

  factory CatalogItem.fromJson(Map<String, dynamic> json) => CatalogItem(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        category: (json['category'] ?? 'tailoring').toString(),
        groupId: (json['groupId'] ?? 'salwar_kamiz').toString(),
        groupTitle: (json['groupTitle'] ?? '').toString(),
        unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
        unitLabel: (json['unitLabel'] ?? 'টি').toString(),
        step: (json['step'] as num?)?.toDouble() ?? 1.0,
        isYardage: json['isYardage'] == true,
        isCustom: json['isCustom'] == true,
      );
}

/// Shop & memo preferences persisted in SharedPreferences.
class ShopSettings {
  const ShopSettings({
    this.shopName = 'লামিয়া টেইলার্স',
    this.appTitle = 'Go Tailor',
    this.ownerName = 'লামিয়া আক্তার',
    this.address = 'উত্তরা, ঢাকা',
    this.phone = '01700-000000',
    this.memoFooter = 'ডেলিভারির সময় এই চালানটি অবশ্যই সঙ্গে আনবেন। ধন্যবাদ!',
    this.largeFont = false,
  });

  final String shopName;
  final String appTitle;
  final String ownerName;
  final String address;
  final String phone;
  final String memoFooter;
  final bool largeFont;

  ShopSettings copyWith({
    String? shopName,
    String? appTitle,
    String? ownerName,
    String? address,
    String? phone,
    String? memoFooter,
    bool? largeFont,
  }) {
    return ShopSettings(
      shopName: shopName ?? this.shopName,
      appTitle: appTitle ?? this.appTitle,
      ownerName: ownerName ?? this.ownerName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      memoFooter: memoFooter ?? this.memoFooter,
      largeFont: largeFont ?? this.largeFont,
    );
  }

  Map<String, dynamic> toJson() => {
        'shopName': shopName,
        'appTitle': appTitle,
        'ownerName': ownerName,
        'address': address,
        'phone': phone,
        'memoFooter': memoFooter,
        'largeFont': largeFont,
      };

  factory ShopSettings.fromJson(Map<String, dynamic> json) => ShopSettings(
        shopName: (json['shopName'] ?? 'লামিয়া টেইলার্স').toString(),
        appTitle: (json['appTitle'] ?? 'Go Tailor').toString(),
        ownerName: (json['ownerName'] ?? 'লামিয়া আক্তার').toString(),
        address: (json['address'] ?? 'উত্তরা, ঢাকা').toString(),
        phone: (json['phone'] ?? '01700-000000').toString(),
        memoFooter: (json['memoFooter'] ??
                'ডেলিভারির সময় এই চালানটি অবশ্যই সঙ্গে আনবেন। ধন্যবাদ!')
            .toString(),
        largeFont: json['largeFont'] == true,
      );
}
