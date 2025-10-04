import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class DatabaseHelper {
  static const String _databaseName = 'crypto_tracker.db';
  static const int _databaseVersion = 1;

  // Portfolio Holdings Table
  static const String portfolioTable = 'portfolio_holdings';
  static const String id = 'id';
  static const String coinId = 'coin_id';
  static const String coinName = 'coin_name';
  static const String coinSymbol = 'coin_symbol';
  static const String coinImage = 'coin_image';
  static const String amount = 'amount';
  static const String purchasePrice = 'purchase_price';
  static const String dateAdded = 'date_added';
  static const String notes = 'notes';

  // API Cache Table
  static const String cacheTable = 'api_cache';
  static const String cacheKey = 'cache_key';
  static const String cacheData = 'cache_data';
  static const String timestamp = 'timestamp';
  static const String expiry = 'expiry';

  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<void> init() async {
    // Configure database factory for web
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    }
    await database; // Initialize database
  }

  static Future<Database> _initDatabase() async {
    String path;

    if (kIsWeb) {
      // For web, use a simple path
      path = _databaseName;
    } else {
      // For mobile/desktop, use proper directory
      final documentsDirectory = await getApplicationDocumentsDirectory();
      path = join(documentsDirectory.path, _databaseName);
    }

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    // Create Portfolio Holdings Table
    await db.execute('''
      CREATE TABLE $portfolioTable (
        $id TEXT PRIMARY KEY,
        $coinId TEXT NOT NULL,
        $coinName TEXT NOT NULL,
        $coinSymbol TEXT NOT NULL,
        $coinImage TEXT,
        $amount REAL NOT NULL,
        $purchasePrice REAL,
        $dateAdded TEXT NOT NULL,
        $notes TEXT
      )
    ''');

    // Create API Cache Table
    await db.execute('''
      CREATE TABLE $cacheTable (
        $cacheKey TEXT PRIMARY KEY,
        $cacheData TEXT NOT NULL,
        $timestamp INTEGER NOT NULL,
        $expiry INTEGER NOT NULL
      )
    ''');
  }

  // Close database
  static Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
