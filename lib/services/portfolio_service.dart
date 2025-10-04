import 'package:sqflite/sqflite.dart';
import '../models/portfolio_holding.dart';
import '../models/crypto_coin.dart';
import '../database/database_helper.dart';
import 'crypto_api_service.dart';

class PortfolioService {
  static Database? _database;

  static Future<void> init() async {
    _database = await DatabaseHelper.database;
  }

  static Database get database {
    if (_database == null) {
      throw Exception('PortfolioService not initialized. Call init() first.');
    }
    return _database!;
  }

  // Add a new holding
  static Future<void> addHolding(PortfolioHolding holding) async {
    await database.insert(
      DatabaseHelper.portfolioTable,
      holding.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Update an existing holding
  static Future<void> updateHolding(PortfolioHolding holding) async {
    await database.update(
      DatabaseHelper.portfolioTable,
      holding.toMap(),
      where: '${DatabaseHelper.id} = ?',
      whereArgs: [holding.id],
    );
  }

  // Delete a holding
  static Future<void> deleteHolding(String id) async {
    await database.delete(
      DatabaseHelper.portfolioTable,
      where: '${DatabaseHelper.id} = ?',
      whereArgs: [id],
    );
  }

  // Get all holdings
  static Future<List<PortfolioHolding>> getAllHoldings() async {
    final List<Map<String, dynamic>> maps = await database.query(
      DatabaseHelper.portfolioTable,
    );
    return maps.map((map) => PortfolioHolding.fromMap(map)).toList();
  }

  // Get holding by ID
  static Future<PortfolioHolding?> getHoldingById(String id) async {
    final List<Map<String, dynamic>> maps = await database.query(
      DatabaseHelper.portfolioTable,
      where: '${DatabaseHelper.id} = ?',
      whereArgs: [id],
    );

    if (maps.isEmpty) return null;
    return PortfolioHolding.fromMap(maps.first);
  }

  // Get holdings by coin ID
  static Future<List<PortfolioHolding>> getHoldingsByCoinId(
    String coinId,
  ) async {
    final List<Map<String, dynamic>> maps = await database.query(
      DatabaseHelper.portfolioTable,
      where: '${DatabaseHelper.coinId} = ?',
      whereArgs: [coinId],
    );
    return maps.map((map) => PortfolioHolding.fromMap(map)).toList();
  }

  // Calculate total portfolio value
  static Future<double> getTotalPortfolioValue() async {
    final holdings = await getAllHoldings();
    double totalValue = 0;

    for (final holding in holdings) {
      try {
        final coinData = await CryptoApiService.getCoinById(holding.coinId);
        totalValue += holding.getCurrentValue(coinData.currentPrice);
      } catch (e) {
        // If API fails, use the average price as fallback
        totalValue += holding.totalValue;
      }
    }

    return totalValue;
  }

  // Calculate 24h change
  static Future<double> get24hChange() async {
    final holdings = await getAllHoldings();
    double totalChange = 0;

    for (final holding in holdings) {
      try {
        final coinData = await CryptoApiService.getCoinById(holding.coinId);
        final currentValue = holding.getCurrentValue(coinData.currentPrice);
        final previousValue = holding.getCurrentValue(
          coinData.currentPrice - coinData.priceChange24h,
        );
        totalChange += (currentValue - previousValue);
      } catch (e) {
        // If API fails, skip this holding
        continue;
      }
    }

    return totalChange;
  }

  // Get portfolio performance data for chart using real market data
  static Future<List<double>> getPortfolioPerformanceData(
    String timeRange,
  ) async {
    final holdings = await getAllHoldings();
    if (holdings.isEmpty) return [];

    try {
      // Get current market data for all holdings
      List<Map<String, dynamic>> holdingsWithData = [];

      for (final holding in holdings) {
        try {
          final coinData = await CryptoApiService.getCoinById(holding.coinId);
          holdingsWithData.add({'holding': holding, 'coinData': coinData});
        } catch (e) {
          print('Error fetching data for ${holding.coinId}: $e');
          // Skip this holding if we can't get market data
        }
      }

      if (holdingsWithData.isEmpty) {
        // If we can't get any market data, return empty list
        return [];
      }

      // Calculate portfolio performance using real sparkline data
      List<double> performanceData = [];

      // Get the sparkline data length (typically 7 days for CoinGecko)
      final firstCoinData = holdingsWithData.first['coinData'] as CryptoCoin;
      final sparklineData = firstCoinData.sparklineData ?? [];

      print('Debug: Holdings count: ${holdingsWithData.length}');
      print('Debug: Sparkline data length: ${sparklineData.length}');
      print('Debug: First coin sparkline: ${firstCoinData.sparklineData}');

      if (sparklineData.isEmpty) {
        // Fallback to current values if no sparkline data
        double currentValue = 0;
        for (final data in holdingsWithData) {
          final holding = data['holding'] as PortfolioHolding;
          final coinData = data['coinData'] as CryptoCoin;
          currentValue += holding.getCurrentValue(coinData.currentPrice);
        }
        print('Debug: Using fallback current value: $currentValue');
        return [currentValue];
      }

      // Calculate portfolio value for each time point using sparkline data
      for (int i = 0; i < sparklineData.length; i++) {
        double portfolioValue = 0;

        for (final data in holdingsWithData) {
          final holding = data['holding'] as PortfolioHolding;
          final coinData = data['coinData'] as CryptoCoin;

          // Use sparkline data if available, otherwise use current price
          double priceAtTime =
              coinData.sparklineData != null &&
                  coinData.sparklineData!.length > i
              ? coinData.sparklineData![i]
              : coinData.currentPrice;

          // Calculate value of this holding at this time point
          portfolioValue += holding.amount * priceAtTime;
        }

        performanceData.add(portfolioValue);
      }

      print('Debug: Raw performance data: $performanceData');

      // Interpolate data based on time range
      final interpolatedData = _interpolatePortfolioData(
        performanceData,
        timeRange,
      );
      print('Debug: Interpolated data: $interpolatedData');
      return interpolatedData;
    } catch (e) {
      print('Error calculating portfolio performance: $e');
      return [];
    }
  }

  // Interpolate portfolio data based on time range
  static List<double> _interpolatePortfolioData(
    List<double> originalData,
    String timeRange,
  ) {
    if (originalData.isEmpty) return originalData;

    int targetLength;
    switch (timeRange) {
      case '1D':
        targetLength = 24; // Hourly data for 1 day
        break;
      case '1W':
        targetLength = 7; // Daily data for 1 week
        break;
      case '1M':
        targetLength = 30; // Daily data for 1 month
        break;
      case '1Y':
        targetLength = 12; // Monthly data for 1 year
        break;
      case 'ALL':
        targetLength = 50; // Extended data
        break;
      default:
        return originalData;
    }

    if (originalData.length == targetLength) return originalData;

    List<double> interpolated = [];
    double step = (originalData.length - 1) / (targetLength - 1);

    for (int i = 0; i < targetLength; i++) {
      double index = i * step;
      int lowerIndex = index.floor();
      int upperIndex = (index.ceil()).clamp(0, originalData.length - 1);

      if (lowerIndex == upperIndex) {
        interpolated.add(originalData[lowerIndex]);
      } else {
        double fraction = index - lowerIndex;
        double interpolatedValue =
            originalData[lowerIndex] +
            fraction * (originalData[upperIndex] - originalData[lowerIndex]);
        interpolated.add(interpolatedValue);
      }
    }

    return interpolated;
  }

  // Get portfolio holdings with current market data
  static Future<List<Map<String, dynamic>>> getHoldingsWithMarketData() async {
    final holdings = await getAllHoldings();
    List<Map<String, dynamic>> holdingsWithData = [];

    for (final holding in holdings) {
      try {
        final coinData = await CryptoApiService.getCoinById(holding.coinId);
        final currentValue = holding.getCurrentValue(coinData.currentPrice);
        final profitLoss = holding.getProfitLoss(coinData.currentPrice);
        final profitLossPercentage = holding.getProfitLossPercentage(
          coinData.currentPrice,
        );

        holdingsWithData.add({
          'holding': holding,
          'currentPrice': coinData.currentPrice,
          'currentValue': currentValue,
          'profitLoss': profitLoss,
          'profitLossPercentage': profitLossPercentage,
          'priceChange24h': coinData.priceChangePercentage24h,
        });
      } catch (e) {
        // If API fails, use holding data without market updates
        holdingsWithData.add({
          'holding': holding,
          'currentPrice': holding.purchasePrice,
          'currentValue': holding.totalValue,
          'profitLoss': 0.0,
          'profitLossPercentage': 0.0,
          'priceChange24h': 0.0,
        });
      }
    }

    return holdingsWithData;
  }
}
