import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../core/bangla_utils.dart';
import '../core/defaults.dart';
import '../models/models.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const _kShopSettings = 'go_tailor_shop_settings_v1';
  static const _kCatalogItems = 'go_tailor_catalog_items_v1';
  static const _kNextChallanNo = 'go_tailor_next_challan_no_v1';

  Database? _db;
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    if (_db != null) return;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'go_tailor.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE orders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            challan_no INTEGER NOT NULL,
            customer_name TEXT NOT NULL,
            customer_phone TEXT NOT NULL,
            normalized_phone TEXT NOT NULL,
            order_date TEXT NOT NULL,
            delivery_date TEXT NOT NULL,
            items_json TEXT NOT NULL,
            measurements_json TEXT NOT NULL,
            total_amount REAL NOT NULL,
            advance_amount REAL NOT NULL,
            due_amount REAL NOT NULL,
            status TEXT NOT NULL,
            note TEXT NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_orders_phone ON orders(normalized_phone)',
        );
        await db.execute(
          'CREATE INDEX idx_orders_challan ON orders(challan_no)',
        );
        await db.execute('''
          CREATE TABLE customers (
            normalized_phone TEXT PRIMARY KEY,
            phone TEXT NOT NULL,
            name TEXT NOT NULL,
            measurements_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  SharedPreferences get prefs {
    final p = _prefs;
    if (p == null) {
      throw StateError('StorageService not initialized.');
    }
    return p;
  }

  Database get db {
    final d = _db;
    if (d == null) {
      throw StateError('StorageService database not initialized.');
    }
    return d;
  }

  // ---- Shop Settings ----
  ShopSettings loadSettings() {
    final raw = prefs.getString(_kShopSettings);
    if (raw == null || raw.isEmpty) return const ShopSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ShopSettings.fromJson(decoded);
      }
      if (decoded is Map) {
        return ShopSettings.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Fallback to defaults if corrupted
    }
    return const ShopSettings();
  }

  Future<void> saveSettings(ShopSettings settings) async {
    await prefs.setString(_kShopSettings, jsonEncode(settings.toJson()));
  }

  // ---- Next Challan No ----
  int loadNextChallanNo() {
    return prefs.getInt(_kNextChallanNo) ?? 1001;
  }

  Future<void> saveNextChallanNo(int nextNo) async {
    await prefs.setInt(_kNextChallanNo, nextNo < 1 ? 1 : nextNo);
  }

  // ---- Master Rate List / Catalog ----
  List<CatalogItem> loadCatalog() {
    final raw = prefs.getString(_kCatalogItems);
    if (raw == null || raw.isEmpty) return buildDefaultCatalog();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List && decoded.isNotEmpty) {
        final items = decoded
            .whereType<Map>()
            .map((e) => CatalogItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (items.isNotEmpty) return items;
      }
    } catch (_) {
      // Fallback to defaults
    }
    return buildDefaultCatalog();
  }

  Future<void> saveCatalog(List<CatalogItem> items) async {
    await prefs.setString(
      _kCatalogItems,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<CatalogItem>> resetCatalogToDefaults() async {
    final defaults = buildDefaultCatalog();
    await saveCatalog(defaults);
    return defaults;
  }

  // ---- Orders ----
  Future<List<OrderRecord>> loadOrders() async {
    final rows = await db.query(
      'orders',
      orderBy: 'order_date DESC, id DESC',
    );
    return rows.map(OrderRecord.fromDbMap).toList();
  }

  Future<OrderRecord> insertOrder(OrderRecord order) async {
    final id = await db.insert('orders', order.toDbMap());
    return order.copyWith(id: id);
  }

  Future<void> updateOrder(OrderRecord order) async {
    if (order.id == null) return;
    await db.update(
      'orders',
      order.toDbMap(),
      where: 'id = ?',
      whereArgs: [order.id],
    );
  }

  Future<void> deleteOrder(int id) async {
    await db.delete('orders', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Customers (মাপ খাতা) ----
  Future<List<CustomerProfile>> loadCustomers() async {
    final rows = await db.query(
      'customers',
      orderBy: 'updated_at DESC',
    );
    return rows.map(CustomerProfile.fromDbMap).toList();
  }

  Future<void> upsertCustomer(CustomerProfile profile) async {
    final key = normalizePhone(profile.phone);
    if (key.isEmpty) return;
    await db.insert(
      'customers',
      profile.copyWith(normalizedPhone: key).toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCustomer(String normalizedPhone) async {
    await db.delete(
      'customers',
      where: 'normalized_phone = ?',
      whereArgs: [normalizedPhone],
    );
  }

  // ---- Full JSON Backup Export / Import ----
  Future<String> exportBackupJson() async {
    final orders = await loadOrders();
    final customers = await loadCustomers();
    final payload = {
      'app': 'Go Tailor',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': loadSettings().toJson(),
      'nextChallanNo': loadNextChallanNo(),
      'catalog': loadCatalog().map((e) => e.toJson()).toList(),
      'customers': customers.map((e) => e.toJson()).toList(),
      'orders': orders.map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<({int ordersCount, int customersCount, int catalogCount})>
      importBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map) {
      throw const FormatException('সঠিক ব্যাকআপ JSON ফাইল নয়।');
    }
    final data = Map<String, dynamic>.from(decoded);

    if (data['settings'] is Map) {
      await saveSettings(
        ShopSettings.fromJson(Map<String, dynamic>.from(data['settings'] as Map)),
      );
    }

    final nextNo = (data['nextChallanNo'] as num?)?.toInt();
    if (nextNo != null && nextNo > 0) {
      await saveNextChallanNo(nextNo);
    }

    var catalogCount = 0;
    if (data['catalog'] is List) {
      final catalog = (data['catalog'] as List)
          .whereType<Map>()
          .map((e) => CatalogItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (catalog.isNotEmpty) {
        await saveCatalog(catalog);
        catalogCount = catalog.length;
      }
    }

    var customersCount = 0;
    var ordersCount = 0;

    await db.transaction((txn) async {
      if (data['customers'] is List) {
        await txn.delete('customers');
        for (final raw in data['customers'] as List) {
          if (raw is Map) {
            final c = CustomerProfile.fromJson(Map<String, dynamic>.from(raw));
            if (c.normalizedPhone.isNotEmpty) {
              await txn.insert(
                'customers',
                c.toDbMap(),
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
              customersCount++;
            }
          }
        }
      }

      if (data['orders'] is List) {
        await txn.delete('orders');
        for (final raw in data['orders'] as List) {
          if (raw is Map) {
            final o = OrderRecord.fromJson(Map<String, dynamic>.from(raw));
            final map = o.toDbMap()..remove('id');
            await txn.insert('orders', map);
            ordersCount++;
          }
        }
      }
    });

    return (
      ordersCount: ordersCount,
      customersCount: customersCount,
      catalogCount: catalogCount,
    );
  }
}
