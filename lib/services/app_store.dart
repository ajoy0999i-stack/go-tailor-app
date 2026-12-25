import 'package:flutter/foundation.dart';
import '../core/bangla_utils.dart';
import '../models/models.dart';
import 'storage_service.dart';

class AppStore extends ChangeNotifier {
  AppStore(this._storage);

  final StorageService _storage;

  bool _loaded = false;
  ShopSettings _settings = const ShopSettings();
  int _nextChallanNo = 1001;
  List<CatalogItem> _catalog = [];
  List<OrderRecord> _orders = [];
  List<CustomerProfile> _customers = [];

  bool get loaded => _loaded;
  ShopSettings get settings => _settings;
  int get nextChallanNo => _nextChallanNo;
  List<CatalogItem> get catalog => List.unmodifiable(_catalog);
  List<OrderRecord> get orders => List.unmodifiable(_orders);
  List<CustomerProfile> get customers => List.unmodifiable(_customers);

  Future<void> loadAll() async {
    await _storage.init();
    _settings = _storage.loadSettings();
    _nextChallanNo = _storage.loadNextChallanNo();
    _catalog = _storage.loadCatalog();
    _orders = await _storage.loadOrders();
    _customers = await _storage.loadCustomers();
    _loaded = true;
    notifyListeners();
  }

  // ---- Summary Metrics ----
  int get todayOrderCount =>
      _orders.where((o) => isSameDay(o.orderDate, DateTime.now())).length;

  int get todayDeliveryCount => _orders
      .where((o) =>
          isSameDay(o.deliveryDate, DateTime.now()) &&
          o.status != OrderStatus.delivered)
      .length;

  double get totalDue =>
      _orders.fold<double>(0.0, (sum, o) => sum + (o.dueAmount > 0 ? o.dueAmount : 0));

  double get totalCollected =>
      _orders.fold<double>(0.0, (sum, o) => sum + o.advanceAmount);

  double get totalRevenue =>
      _orders.fold<double>(0.0, (sum, o) => sum + o.totalAmount);

  double get totalTailoringRevenue => _orders.fold<double>(
        0.0,
        (sum, o) =>
            sum +
            o.items
                .where((i) => i.category == 'tailoring')
                .fold<double>(0.0, (s, i) => s + i.lineTotal),
      );

  double get totalRetailRevenue => _orders.fold<double>(
        0.0,
        (sum, o) =>
            sum +
            o.items
                .where((i) => i.category == 'retail')
                .fold<double>(0.0, (s, i) => s + i.lineTotal),
      );

  int countByStatus(OrderStatus status) =>
      _orders.where((o) => o.status == status).length;

  int get dueOrderCount => _orders.where((o) => o.hasDue).length;

  // ---- Search & Filter Helpers ----
  CustomerProfile? findCustomerByPhone(String phone) {
    final normalized = normalizePhone(phone);
    if (normalized.isEmpty) return null;
    for (final c in _customers) {
      if (c.normalizedPhone == normalized) return c;
    }
    if (normalized.length >= 6) {
      for (final c in _customers) {
        if (c.normalizedPhone.endsWith(normalized) ||
            c.normalizedPhone.contains(normalized)) {
          return c;
        }
      }
    }
    return null;
  }

  List<CatalogItem> itemsForGroup(String groupId) =>
      _catalog.where((i) => i.groupId == groupId).toList();

  List<CatalogItem> itemsForCategory(String category) =>
      _catalog.where((i) => i.category == category).toList();

  // ---- Settings & Next Challan ----
  Future<void> updateSettings(ShopSettings updated) async {
    _settings = updated;
    await _storage.saveSettings(updated);
    notifyListeners();
  }

  Future<void> setLargeFont(bool largeFont) async {
    await updateSettings(_settings.copyWith(largeFont: largeFont));
  }

  Future<void> updateNextChallanNo(int nextNo) async {
    final safe = nextNo < 1 ? 1 : nextNo;
    _nextChallanNo = safe;
    await _storage.saveNextChallanNo(safe);
    notifyListeners();
  }

  // ---- Catalog / Persistent Tap-to-Edit Pricing ----
  Future<void> updateCatalogItemPrice(String itemId, double newPrice) async {
    final safe = newPrice < 0 ? 0.0 : newPrice;
    _catalog = _catalog
        .map((e) => e.id == itemId ? e.copyWith(unitPrice: safe) : e)
        .toList();
    await _storage.saveCatalog(_catalog);
    notifyListeners();
  }

  Future<void> updateCatalogItem(CatalogItem updated) async {
    _catalog =
        _catalog.map((e) => e.id == updated.id ? updated : e).toList();
    await _storage.saveCatalog(_catalog);
    notifyListeners();
  }

  Future<void> addCatalogItem(CatalogItem item) async {
    _catalog = [..._catalog, item];
    await _storage.saveCatalog(_catalog);
    notifyListeners();
  }

  Future<void> deleteCatalogItem(String itemId) async {
    _catalog = _catalog.where((e) => e.id != itemId).toList();
    await _storage.saveCatalog(_catalog);
    notifyListeners();
  }

  Future<void> resetCatalogToDefaults() async {
    _catalog = await _storage.resetCatalogToDefaults();
    notifyListeners();
  }

  // ---- Orders ----
  Future<OrderRecord> createOrder({
    required String customerName,
    required String customerPhone,
    required DateTime deliveryDate,
    required List<OrderItem> items,
    required List<GarmentMeasurement> measurements,
    required double advanceAmount,
    String note = '',
    OrderStatus status = OrderStatus.pending,
  }) async {
    final challanNo = _nextChallanNo;
    final total = items.fold<double>(0.0, (sum, i) => sum + i.lineTotal);
    final safeAdvance = advanceAmount.clamp(0.0, total);
    final due = (total - safeAdvance).clamp(0.0, double.infinity);
    final normalized = normalizePhone(customerPhone);

    final record = OrderRecord(
      challanNo: challanNo,
      customerName: customerName.trim().isEmpty ? 'অতিথি কাস্টমার' : customerName.trim(),
      customerPhone: customerPhone.trim(),
      normalizedPhone: normalized,
      orderDate: DateTime.now(),
      deliveryDate: deliveryDate,
      items: items,
      measurements: measurements.where((m) => m.hasAnyData).toList(),
      totalAmount: total,
      advanceAmount: safeAdvance,
      dueAmount: due,
      status: status,
      note: note.trim(),
    );

    final saved = await _storage.insertOrder(record);
    _orders = [saved, ..._orders];

    // Advance next challan number
    _nextChallanNo = challanNo + 1;
    await _storage.saveNextChallanNo(_nextChallanNo);

    // Update customer profile for auto-fill & মাপ খাতা
    if (normalized.isNotEmpty) {
      await _mergeCustomerMeasurements(
        phone: customerPhone.trim(),
        normalizedPhone: normalized,
        name: record.customerName,
        newMeasurements: record.measurements,
      );
    }

    notifyListeners();
    return saved;
  }

  Future<void> _mergeCustomerMeasurements({
    required String phone,
    required String normalizedPhone,
    required String name,
    required List<GarmentMeasurement> newMeasurements,
  }) async {
    final existing = findCustomerByPhone(normalizedPhone);
    final mergedByCategory = <String, GarmentMeasurement>{};
    if (existing != null) {
      for (final m in existing.measurements) {
        mergedByCategory[m.category] = m;
      }
    }
    for (final m in newMeasurements) {
      if (m.hasAnyData) {
        mergedByCategory[m.category] = m;
      }
    }
    final profile = CustomerProfile(
      normalizedPhone: normalizedPhone,
      phone: phone,
      name: name,
      measurements: mergedByCategory.values.toList(),
      updatedAt: DateTime.now(),
    );
    await _storage.upsertCustomer(profile);
    _customers = [
      profile,
      ..._customers.where((c) => c.normalizedPhone != normalizedPhone),
    ];
  }

  Future<void> updateOrder(OrderRecord updated) async {
    await _storage.updateOrder(updated);
    _orders = _orders.map((o) => o.id == updated.id ? updated : o).toList();
    if (updated.normalizedPhone.isNotEmpty && updated.measurements.isNotEmpty) {
      await _mergeCustomerMeasurements(
        phone: updated.customerPhone,
        normalizedPhone: updated.normalizedPhone,
        name: updated.customerName,
        newMeasurements: updated.measurements,
      );
    }
    notifyListeners();
  }

  Future<void> updateOrderStatus(OrderRecord order, OrderStatus status) async {
    await updateOrder(order.copyWith(status: status));
  }

  Future<void> collectPayment(OrderRecord order, double extraAmount) async {
    if (extraAmount <= 0) return;
    final newAdvance = (order.advanceAmount + extraAmount).clamp(0.0, order.totalAmount);
    final newDue = (order.totalAmount - newAdvance).clamp(0.0, double.infinity);
    await updateOrder(
      order.copyWith(advanceAmount: newAdvance, dueAmount: newDue),
    );
  }

  Future<void> deleteOrder(OrderRecord order) async {
    if (order.id == null) return;
    await _storage.deleteOrder(order.id!);
    _orders = _orders.where((o) => o.id != order.id).toList();
    notifyListeners();
  }

  // ---- Customers (মাপ খাতা) ----
  Future<void> saveCustomerProfile(CustomerProfile profile) async {
    final normalized = normalizePhone(profile.phone);
    if (normalized.isEmpty) return;
    final clean = profile.copyWith(
      normalizedPhone: normalized,
      updatedAt: DateTime.now(),
    );
    await _storage.upsertCustomer(clean);
    _customers = [
      clean,
      ..._customers.where((c) => c.normalizedPhone != normalized),
    ];
    notifyListeners();
  }

  Future<void> deleteCustomer(String normalizedPhone) async {
    await _storage.deleteCustomer(normalizedPhone);
    _customers =
        _customers.where((c) => c.normalizedPhone != normalizedPhone).toList();
    notifyListeners();
  }

  // ---- Backup / Restore ----
  Future<String> exportBackupJson() => _storage.exportBackupJson();

  Future<({int ordersCount, int customersCount, int catalogCount})>
      importBackupJson(String jsonString) async {
    final result = await _storage.importBackupJson(jsonString);
    await loadAll();
    return result;
  }
}
