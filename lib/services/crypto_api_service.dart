import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import '../models/crypto_coin.dart';
import '../database/database_helper.dart';

// Cache entry class for SQLite storage
class CacheEntry {
  final List<Map<String, dynamic>> data; // Store raw JSON
  final DateTime timestamp;
  final Duration expiry;

  CacheEntry(this.data, this.timestamp, {Duration? expiry})
    : expiry = expiry ?? const Duration(seconds: 30);

  bool get isExpired => DateTime.now().difference(timestamp) > expiry;

  Map<String, dynamic> toMap() => {
    'cache_key': '', // Will be set when storing
    'cache_data': json.encode(data),
    'timestamp': timestamp.millisecondsSinceEpoch,
    'expiry': timestamp.add(expiry).millisecondsSinceEpoch,
  };

  factory CacheEntry.fromMap(Map<String, dynamic> map) => CacheEntry(
    List<Map<String, dynamic>>.from(json.decode(map['cache_data'])),
    DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
    expiry: Duration(milliseconds: map['expiry'] - map['timestamp']),
  );
}

class CryptoApiService {
  static const String baseUrl = 'https://api.coingecko.com/api/v3';
  static const String apiKey = 'CG-21Q3KGwVFmp4LfCszLVSbZeU';

  static Database? _database;

  // Initialize database
  static Future<void> init() async {
    _database = await DatabaseHelper.database;
  }

  static Database get database {
    if (_database == null) {
      throw Exception('CryptoApiService not initialized. Call init() first.');
    }
    return _database!;
  }

  static Future<List<CryptoCoin>> getCoins({
    int page = 1,
    int perPage = 30,
    String vsCurrency = 'usd',
    String order = 'market_cap_desc',
    bool sparkline = true,
    String priceChangePercentage = '24h',
  }) async {
    final cacheKey =
        'coins_${page}_${perPage}_${vsCurrency}_${order}_${sparkline}_$priceChangePercentage';

    try {
      final List<Map<String, dynamic>> maps = await database.query(
        DatabaseHelper.cacheTable,
        where: '${DatabaseHelper.cacheKey} = ?',
        whereArgs: [cacheKey],
      );

      if (maps.isNotEmpty) {
        final cacheEntry = CacheEntry.fromMap(maps.first);
        if (!cacheEntry.isExpired) {
          return cacheEntry.data
              .map((json) => CryptoCoin.fromJson(json))
              .toList();
        } else {
          // Remove expired cache
          await database.delete(
            DatabaseHelper.cacheTable,
            where: '${DatabaseHelper.cacheKey} = ?',
            whereArgs: [cacheKey],
          );
        }
      }
    } catch (e) {
      // Clear corrupted cache
      await database.delete(
        DatabaseHelper.cacheTable,
        where: '${DatabaseHelper.cacheKey} = ?',
        whereArgs: [cacheKey],
      );
    }

    try {
      final uri = Uri.parse('$baseUrl/coins/markets').replace(
        queryParameters: {
          'vs_currency': vsCurrency,
          'order': order,
          'per_page': perPage.toString(),
          'page': page.toString(),
          'sparkline': sparkline.toString(),
          'price_change_percentage': priceChangePercentage,
          'x_cg_demo_api_key': apiKey,
        },
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final coins = data.map((json) => CryptoCoin.fromJson(json)).toList();

        // Cache the data
        final cacheEntry = CacheEntry(
          data.cast<Map<String, dynamic>>().toList(),
          DateTime.now(),
          expiry: const Duration(seconds: 30),
        );

        await database.insert(DatabaseHelper.cacheTable, {
          'cache_key': cacheKey,
          'cache_data': json.encode(cacheEntry.data),
          'timestamp': cacheEntry.timestamp.millisecondsSinceEpoch,
          'expiry': cacheEntry.timestamp
              .add(cacheEntry.expiry)
              .millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        return coins;
      } else {
        throw Exception('Failed to load coins: ${response.statusCode}');
      }
    } catch (e) {
      // Try to return cached data even if expired
      try {
        final List<Map<String, dynamic>> maps = await database.query(
          DatabaseHelper.cacheTable,
          where: '${DatabaseHelper.cacheKey} = ?',
          whereArgs: [cacheKey],
        );

        if (maps.isNotEmpty) {
          final cacheEntry = CacheEntry.fromMap(maps.first);
          return cacheEntry.data
              .map((json) => CryptoCoin.fromJson(json))
              .toList();
        }
      } catch (e) {
        // Ignore cache errors
      }
      throw Exception('Error fetching coins: $e');
    }
  }

  static Future<CryptoCoin> getCoinById(String id) async {
    final cacheKey = 'coin_$id';

    try {
      final List<Map<String, dynamic>> maps = await database.query(
        DatabaseHelper.cacheTable,
        where: '${DatabaseHelper.cacheKey} = ?',
        whereArgs: [cacheKey],
      );

      if (maps.isNotEmpty) {
        final cacheEntry = CacheEntry.fromMap(maps.first);
        if (!cacheEntry.isExpired) {
          return CryptoCoin.fromJson(cacheEntry.data.first);
        } else {
          // Remove expired cache
          await database.delete(
            DatabaseHelper.cacheTable,
            where: '${DatabaseHelper.cacheKey} = ?',
            whereArgs: [cacheKey],
          );
        }
      }
    } catch (e) {
      // Clear corrupted cache
      await database.delete(
        DatabaseHelper.cacheTable,
        where: '${DatabaseHelper.cacheKey} = ?',
        whereArgs: [cacheKey],
      );
    }

    try {
      final uri = Uri.parse('$baseUrl/coins/$id').replace(
        queryParameters: {
          'localization': 'false',
          'tickers': 'false',
          'market_data': 'true',
          'community_data': 'false',
          'developer_data': 'false',
          'sparkline': 'true',
          'x_cg_demo_api_key': apiKey,
        },
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final coin = CryptoCoin.fromDetailJson(data);

        // Cache the data
        final cacheEntry = CacheEntry(
          [coin.toJson()],
          DateTime.now(),
          expiry: const Duration(seconds: 30),
        );

        await database.insert(DatabaseHelper.cacheTable, {
          'cache_key': cacheKey,
          'cache_data': json.encode(cacheEntry.data),
          'timestamp': cacheEntry.timestamp.millisecondsSinceEpoch,
          'expiry': cacheEntry.timestamp
              .add(cacheEntry.expiry)
              .millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        return coin;
      } else {
        throw Exception('Failed to load coin: ${response.statusCode}');
      }
    } catch (e) {
      // Try to return cached data even if expired
      try {
        final List<Map<String, dynamic>> maps = await database.query(
          DatabaseHelper.cacheTable,
          where: '${DatabaseHelper.cacheKey} = ?',
          whereArgs: [cacheKey],
        );

        if (maps.isNotEmpty) {
          final cacheEntry = CacheEntry.fromMap(maps.first);
          return CryptoCoin.fromJson(cacheEntry.data.first);
        }
      } catch (e) {
        // Ignore cache errors
      }
      throw Exception('Error fetching coin: $e');
    }
  }

  // Cache management methods
  static Future<void> clearCache() async {
    await database.delete(DatabaseHelper.cacheTable);
  }

  static Future<void> clearExpiredCache() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.delete(
      DatabaseHelper.cacheTable,
      where: '${DatabaseHelper.expiry} < ?',
      whereArgs: [now],
    );
  }

  static Future<int> get cacheSize async {
    final result = await database.rawQuery(
      'SELECT COUNT(*) FROM ${DatabaseHelper.cacheTable}',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  static Future<List<String>> get cacheKeys async {
    final List<Map<String, dynamic>> maps = await database.query(
      DatabaseHelper.cacheTable,
      columns: [DatabaseHelper.cacheKey],
    );
    return maps.map((map) => map[DatabaseHelper.cacheKey] as String).toList();
  }

  static Future<void> refreshCache(String cacheKey) async {
    await database.delete(
      DatabaseHelper.cacheTable,
      where: '${DatabaseHelper.cacheKey} = ?',
      whereArgs: [cacheKey],
    );
  }

  static void startAutoRefresh() {
    // This would typically be called from the app initialization
    // For now, we'll rely on the cache expiry check during requests
  }
}
