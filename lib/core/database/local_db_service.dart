import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDbService {
  LocalDbService._();
  static final LocalDbService instance = LocalDbService._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'volt_engineering_v2.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. جدول المشاريع الهندسية
    await db.execute('''
      CREATE TABLE projects (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        client TEXT,
        location TEXT,
        standard TEXT NOT NULL DEFAULT 'IEC 60364',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // 2. جدول اللوحات الكهربائية (MDB | SMDB | DB)
    await db.execute('''
      CREATE TABLE panels (
        id TEXT PRIMARY KEY,
        project_id TEXT NOT NULL,
        parent_panel_id TEXT,
        type TEXT NOT NULL,
        name TEXT NOT NULL,
        voltage REAL NOT NULL DEFAULT 400.0,
        phases INTEGER NOT NULL DEFAULT 3,
        diversity_factor REAL NOT NULL DEFAULT 0.85,
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');

    // 3. جدول الدوائر الفرعية داخل اللوحات
    await db.execute('''
      CREATE TABLE circuits (
        id TEXT PRIMARY KEY,
        panel_id TEXT NOT NULL,
        name TEXT NOT NULL,
        phase TEXT NOT NULL,
        breaker_ref TEXT,
        FOREIGN KEY (panel_id) REFERENCES panels(id) ON DELETE CASCADE
      )
    ''');

    // 4. جدول أنواع الأجهزة القياسية (المرجعي)
    await db.execute('''
      CREATE TABLE device_types (
        id TEXT PRIMARY KEY,
        name_ar TEXT NOT NULL,
        name_en TEXT NOT NULL,
        category TEXT NOT NULL,
        default_power_w REAL NOT NULL,
        default_pf REAL NOT NULL,
        default_demand_factor REAL NOT NULL,
        default_diversity_factor REAL NOT NULL
      )
    ''');

    // 5. جدول عناصر الأحمال الكهربائية
    await db.execute('''
      CREATE TABLE load_items (
        id TEXT PRIMARY KEY,
        circuit_id TEXT,
        device_type_id TEXT NOT NULL,
        custom_name TEXT NOT NULL,
        qty INTEGER NOT NULL DEFAULT 1,
        rated_power_w REAL NOT NULL,
        voltage REAL NOT NULL DEFAULT 230.0,
        pf REAL NOT NULL DEFAULT 0.85,
        demand_factor REAL NOT NULL DEFAULT 1.0,
        diversity_factor REAL NOT NULL DEFAULT 1.0,
        load_factor REAL NOT NULL DEFAULT 0.80,
        hours_per_day REAL NOT NULL DEFAULT 8.0,
        notes TEXT
      )
    ''');

    // 6. جدول لقطات وسجل الحسابات (Snapshots)
    await db.execute('''
      CREATE TABLE calculation_snapshots (
        id TEXT PRIMARY KEY,
        project_id TEXT,
        type TEXT NOT NULL,
        input_json TEXT NOT NULL,
        result_json TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await _seedDefaultDeviceTypes(db);
  }

  Future<void> _seedDefaultDeviceTypes(Database db) async {
    final batch = db.batch();
    final presets = [
      {
        'id': 'led_lighting',
        'name_ar': 'كشاف إنارة LED صناعي/مكتبي',
        'name_en': 'LED Lighting Fixture',
        'category': 'LIGHTING',
        'default_power_w': 60.0,
        'default_pf': 0.92,
        'default_demand_factor': 1.0,
        'default_diversity_factor': 0.90,
      },
      {
        'id': 'power_socket',
        'name_ar': 'مأخذ قوى عام (Socket 13A/16A)',
        'name_en': 'General Power Socket',
        'category': 'SOCKETS',
        'default_power_w': 300.0,
        'default_pf': 0.85,
        'default_demand_factor': 0.50,
        'default_diversity_factor': 0.70,
      },
      {
        'id': 'split_ac',
        'name_ar': 'مكيف سبليت (2 طن / 24000 BTU)',
        'name_en': 'Split AC Unit (2 Ton)',
        'category': 'HVAC',
        'default_power_w': 2200.0,
        'default_pf': 0.85,
        'default_demand_factor': 1.0,
        'default_diversity_factor': 0.85,
      },
      {
        'id': 'central_hvac',
        'name_ar': 'وحدة تكييف مركزي / تشيلر (3 فاز)',
        'name_en': 'Central HVAC Package (3-Phase)',
        'category': 'HVAC',
        'default_power_w': 15000.0,
        'default_pf': 0.82,
        'default_demand_factor': 1.0,
        'default_diversity_factor': 0.90,
      },
      {
        'id': 'induction_motor',
        'name_ar': 'محرك حثي ثلاثي الطور / مضخة',
        'name_en': '3-Phase Induction Motor / Pump',
        'category': 'MOTORS',
        'default_power_w': 7500.0,
        'default_pf': 0.84,
        'default_demand_factor': 1.0,
        'default_diversity_factor': 0.85,
      },
      {
        'id': 'water_heater',
        'name_ar': 'سخان مياه كهربائي',
        'name_en': 'Electric Water Heater',
        'category': 'HEATING',
        'default_power_w': 2000.0,
        'default_pf': 0.99,
        'default_demand_factor': 0.80,
        'default_diversity_factor': 0.75,
      },
      {
        'id': 'ev_charger',
        'name_ar': 'شاحن مركبة كهربائية (EV Charger)',
        'name_en': 'EV AC Charger (3-Phase)',
        'category': 'EV',
        'default_power_w': 11000.0,
        'default_pf': 0.98,
        'default_demand_factor': 1.0,
        'default_diversity_factor': 0.90,
      },
    ];

    for (final item in presets) {
      batch.insert('device_types', item);
    }
    await batch.commit(noResult: true);
  }
}