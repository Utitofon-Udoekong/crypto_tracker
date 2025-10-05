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

  // Get portfolio change for any time range
  static Future<double> getPortfolioChange(String timeRange) async {
    final holdings = await getAllHoldings();
    double totalChange = 0;

    // Find the earliest holding date to determine effective time range
    DateTime earliestDate = DateTime.now();
    for (final holding in holdings) {
      if (holding.dateAdded.isBefore(earliestDate)) {
        earliestDate = holding.dateAdded;
      }
    }

    // Get the effective time range based on actual data availability
    String effectiveTimeRange = getEffectiveTimeRange(timeRange, earliestDate);
    print(
      'Debug: Portfolio change - requested: $timeRange, effective: $effectiveTimeRange',
    );

    for (final holding in holdings) {
      try {
        final coinData = await CryptoApiService.getCoinById(holding.coinId);
        final currentValue = holding.getCurrentValue(coinData.currentPrice);

        // Calculate previous value based on EFFECTIVE time range, not requested
        double percentageChange = _getPercentageChangeForTimeRange(
          coinData,
          effectiveTimeRange,
        );
        double previousPrice =
            coinData.currentPrice / (1 + (percentageChange / 100));
        double previousValue = holding.getCurrentValue(previousPrice);

        totalChange += (currentValue - previousValue);
      } catch (e) {
        // If API fails, skip this holding
        continue;
      }
    }

    return totalChange;
  }

  // Get the appropriate percentage change for a given time range
  static double _getPercentageChangeForTimeRange(
    CryptoCoin coinData,
    String timeRange,
  ) {
    switch (timeRange) {
      case '1D':
        return coinData.priceChangePercentage24h;
      case '1W':
        return coinData.priceChangePercentage7d;
      case '2W':
        return coinData.priceChangePercentage14d;
      case '1M':
        return coinData.priceChangePercentage30d;
      case '2M':
        return coinData.priceChangePercentage60d;
      case '6M':
        return coinData.priceChangePercentage200d;
      case '1Y':
        return coinData.priceChangePercentage1y;
      case 'Since Purchase':
        // For very new holdings, use 24h change as approximation
        return coinData.priceChangePercentage24h;
      case 'ALL':
        // For all-time data, use 1-year change as approximation
        return coinData.priceChangePercentage1y;
      default:
        // Handle dynamic formats like "4D", "2W", "3M"
        if (timeRange.endsWith('D')) {
          // For days, use 24h change as approximation
          return coinData.priceChangePercentage24h;
        } else if (timeRange.endsWith('W')) {
          // For weeks, use 7d change as approximation
          return coinData.priceChangePercentage7d;
        } else if (timeRange.endsWith('M')) {
          // For months, use 30d change as approximation
          return coinData.priceChangePercentage30d;
        }
        return coinData.priceChangePercentage24h;
    }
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
          print(
            'Debug: Coin ${holding.coinId} sparkline data: ${coinData.sparklineData?.length ?? 0} points',
          );
          if (coinData.sparklineData != null &&
              coinData.sparklineData!.isNotEmpty) {
            print(
              'Debug: First few sparkline values for ${holding.coinId}: ${coinData.sparklineData!.take(3).toList()}',
            );
          }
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

      // Calculate performance based on actual holding periods
      return await _calculatePortfolioPerformanceFromHoldings(
        holdingsWithData,
        timeRange,
      );
    } catch (e) {
      print('Error calculating portfolio performance: $e');
      return [];
    }
  }

  // Calculate portfolio performance based on actual holding periods
  static Future<List<double>> _calculatePortfolioPerformanceFromHoldings(
    List<Map<String, dynamic>> holdingsWithData,
    String timeRange,
  ) async {
    // Find the earliest and latest dates in the portfolio
    DateTime earliestDate = DateTime.now();
    DateTime latestDate = DateTime.now();

    for (final data in holdingsWithData) {
      final holding = data['holding'] as PortfolioHolding;
      if (holding.dateAdded.isBefore(earliestDate)) {
        earliestDate = holding.dateAdded;
      }
    }

    print('Debug: Earliest holding date: $earliestDate');
    print('Debug: Latest date: $latestDate');
    print('Debug: Time range: $timeRange');

    // Calculate the number of data points based on time range
    int dataPoints = _getDataPointsForTimeRange(timeRange, earliestDate);
    print('Debug: Data points needed: $dataPoints');

    List<double> performanceData = [];

    // Generate data points from earliest date to now
    for (int i = 0; i < dataPoints; i++) {
      DateTime currentDate = earliestDate.add(
        Duration(
          days:
              (i *
                      (latestDate.difference(earliestDate).inDays /
                          (dataPoints - 1)))
                  .round(),
        ),
      );

      double portfolioValue = 0;
      bool hasValidData = false;

      for (final data in holdingsWithData) {
        final holding = data['holding'] as PortfolioHolding;
        final coinData = data['coinData'] as CryptoCoin;

        // Only include holdings that were purchased by this date
        if (holding.dateAdded.isBefore(currentDate) ||
            holding.dateAdded.isAtSameMomentAs(currentDate)) {
          // Use historical price data if available, otherwise use current price
          double priceAtDate = await _getHistoricalPrice(
            coinData,
            currentDate,
            dataPoints,
            i,
          );

          portfolioValue += holding.amount * priceAtDate;
          hasValidData = true;
        }
      }

      if (hasValidData) {
        performanceData.add(portfolioValue);
      }
    }

    print('Debug: Calculated performance data: $performanceData');
    return performanceData;
  }

  // Get number of data points based on time range, adjusted for actual data availability
  static int _getDataPointsForTimeRange(
    String timeRange,
    DateTime earliestDate,
  ) {
    DateTime now = DateTime.now();
    int daysSinceEarliest = now.difference(earliestDate).inDays;

    print('Debug: Days since earliest holding: $daysSinceEarliest');
    print('Debug: Requested time range: $timeRange');

    // Calculate desired data points based on time range
    int desiredDataPoints;
    switch (timeRange) {
      case '1D':
        desiredDataPoints = 24; // Hourly data for 1 day
        break;
      case '1W':
        desiredDataPoints = 7; // Daily data for 1 week
        break;
      case '1M':
        desiredDataPoints = 30; // Daily data for 1 month
        break;
      case '1Y':
        desiredDataPoints = 12; // Monthly data for 1 year
        break;
      case 'ALL':
        // Use actual days since earliest holding, max 365
        return daysSinceEarliest > 365 ? 365 : daysSinceEarliest + 1;
      default:
        desiredDataPoints = 7;
    }

    // Adjust data points based on actual data availability
    int actualDataPoints;
    if (timeRange == '1D' && daysSinceEarliest < 1) {
      // If holding is less than 1 day old, use hourly data for actual duration
      actualDataPoints = (daysSinceEarliest * 24).clamp(2, 24);
    } else if (timeRange == '1W' && daysSinceEarliest < 7) {
      // If holding is less than 1 week old, use daily data for actual duration
      actualDataPoints = daysSinceEarliest.clamp(2, 7);
    } else if (timeRange == '1M' && daysSinceEarliest < 30) {
      // If holding is less than 1 month old, use daily data for actual duration
      actualDataPoints = daysSinceEarliest.clamp(2, 30);
    } else if (timeRange == '1Y' && daysSinceEarliest < 365) {
      // If holding is less than 1 year old, use monthly data for actual duration
      actualDataPoints = (daysSinceEarliest / 30).ceil().clamp(2, 12);
    } else {
      // Use desired data points if we have enough data
      actualDataPoints = desiredDataPoints;
    }

    print('Debug: Desired data points: $desiredDataPoints');
    print('Debug: Actual data points: $actualDataPoints');

    return actualDataPoints;
  }

  // Get the effective time range based on actual data availability
  static String getEffectiveTimeRange(
    String requestedRange,
    DateTime earliestDate,
  ) {
    DateTime now = DateTime.now();
    int daysSinceEarliest = now.difference(earliestDate).inDays;

    // If we have enough data for the requested range, return it
    if (requestedRange == '1D' && daysSinceEarliest >= 1) return '1D';
    if (requestedRange == '1W' && daysSinceEarliest >= 7) return '1W';
    if (requestedRange == '1M' && daysSinceEarliest >= 30) return '1M';
    if (requestedRange == '1Y' && daysSinceEarliest >= 365) return '1Y';

    // Otherwise, return the actual available range
    if (daysSinceEarliest < 1) return 'Since Purchase';
    if (daysSinceEarliest < 7) return '${daysSinceEarliest}D';
    if (daysSinceEarliest < 30) return '${(daysSinceEarliest / 7).ceil()}W';
    if (daysSinceEarliest < 365) return '${(daysSinceEarliest / 30).ceil()}M';

    return 'ALL';
  }

  // Get valid time ranges based on actual holding period
  static List<String> getValidTimeRanges(List<Map<String, dynamic>> holdings) {
    if (holdings.isEmpty) {
      return ['1D', '1W', '1M', '1Y', 'ALL']; // Default options if no holdings
    }

    // Find the earliest holding date
    DateTime earliestDate = DateTime.now();
    for (final holdingData in holdings) {
      final holding = holdingData['holding'] as PortfolioHolding;
      if (holding.dateAdded.isBefore(earliestDate)) {
        earliestDate = holding.dateAdded;
      }
    }

    DateTime now = DateTime.now();
    int daysSinceEarliest = now.difference(earliestDate).inDays;

    List<String> validRanges = [];

    // Always include ALL as it shows all available data
    validRanges.add('ALL');

    // Add time ranges based on actual data availability
    if (daysSinceEarliest >= 1) {
      validRanges.add('1D');
    }
    if (daysSinceEarliest >= 7) {
      validRanges.add('1W');
    }
    if (daysSinceEarliest >= 30) {
      validRanges.add('1M');
    }
    if (daysSinceEarliest >= 365) {
      validRanges.add('1Y');
    }

    // If no standard ranges are valid, add a custom range
    if (validRanges.length == 1) {
      // Only 'ALL' is valid
      if (daysSinceEarliest < 1) {
        validRanges.insert(0, 'Since Purchase');
      } else if (daysSinceEarliest < 7) {
        validRanges.insert(0, '${daysSinceEarliest}D');
      } else if (daysSinceEarliest < 30) {
        validRanges.insert(0, '${(daysSinceEarliest / 7).ceil()}W');
      } else if (daysSinceEarliest < 365) {
        validRanges.insert(0, '${(daysSinceEarliest / 30).ceil()}M');
      }
    }

    return validRanges;
  }

  // Get historical price for a specific date using sparkline data or extended time range data
  static Future<double> _getHistoricalPrice(
    CryptoCoin coinData,
    DateTime targetDate,
    int totalDataPoints,
    int currentIndex,
  ) async {
    // Use sparkline data if available (7-day historical data from CoinGecko)
    if (coinData.sparklineData != null && coinData.sparklineData!.isNotEmpty) {
      // Calculate which sparkline data point to use based on time progression
      double progress = currentIndex / (totalDataPoints - 1);
      int sparklineIndex = (progress * (coinData.sparklineData!.length - 1))
          .round();

      // Clamp to valid range
      sparklineIndex = sparklineIndex.clamp(
        0,
        coinData.sparklineData!.length - 1,
      );

      double historicalPrice = coinData.sparklineData![sparklineIndex];

      print(
        'Debug: Historical price for index $currentIndex: $historicalPrice (from sparkline)',
      );
      return historicalPrice;
    }

    // Use extended time range data for more accurate historical simulation
    double currentPrice = coinData.currentPrice;
    double timeProgress = currentIndex / (totalDataPoints - 1);

    // Determine which time range percentage change to use based on data points
    double percentageChange = 0.0;
    if (totalDataPoints <= 24) {
      // 1D or less - use 24h change
      percentageChange = coinData.priceChangePercentage24h;
    } else if (totalDataPoints <= 168) {
      // 1W - use 7d change
      percentageChange = coinData.priceChangePercentage7d;
    } else if (totalDataPoints <= 336) {
      // 2W - use 14d change
      percentageChange = coinData.priceChangePercentage14d;
    } else if (totalDataPoints <= 720) {
      // 1M - use 30d change
      percentageChange = coinData.priceChangePercentage30d;
    } else if (totalDataPoints <= 1440) {
      // 2M - use 60d change
      percentageChange = coinData.priceChangePercentage60d;
    } else if (totalDataPoints <= 4380) {
      // 6M - use 200d change
      percentageChange = coinData.priceChangePercentage200d;
    } else {
      // 1Y+ - use 1y change
      percentageChange = coinData.priceChangePercentage1y;
    }

    // Apply the percentage change progressively over time
    // Earlier points should be closer to the historical price
    // Later points should be closer to current price
    double historicalVariation = (percentageChange / 100) * (1 - timeProgress);
    double simulatedPrice = currentPrice * (1 - historicalVariation);

    print(
      'Debug: Simulated price for index $currentIndex: $simulatedPrice (using ${percentageChange.toStringAsFixed(2)}% change)',
    );
    return simulatedPrice;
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
