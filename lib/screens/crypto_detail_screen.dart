import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/crypto_coin.dart';
import '../services/crypto_api_service.dart';
import '../widgets/formatted_number_text.dart';
import '../utils/number_formatter.dart';

class CryptoDetailScreen extends StatefulWidget {
  final CryptoCoin coin;

  const CryptoDetailScreen({super.key, required this.coin});

  @override
  State<CryptoDetailScreen> createState() => _CryptoDetailScreenState();
}

class _CryptoDetailScreenState extends State<CryptoDetailScreen> {
  String selectedTimeRange = '24H';
  bool isFavorited = false;
  bool isLoadingChart = false;
  List<double> chartData = [];
  CryptoCoin? updatedCoin;

  final List<String> timeRanges = ['24H', '1W', '1M', '1Y', 'All'];

  @override
  void initState() {
    super.initState();
    chartData = widget.coin.priceHistory;
    updatedCoin = widget.coin;
  }

  Future<void> _loadChartData(String timeRange) async {
    setState(() {
      isLoadingChart = true;
    });

    try {
      // Fetch real market data from CoinGecko API
      final coinData = await CryptoApiService.getCoinById(widget.coin.id);

      List<double> newData = [];

      switch (timeRange) {
        case '24H':
          // Use the sparkline data from the API (7-day data)
          newData = coinData.sparklineData ?? widget.coin.priceHistory;
          break;
        case '1W':
          // Use the sparkline data from the API (7-day data)
          newData = coinData.sparklineData ?? widget.coin.priceHistory;
          break;
        case '1M':
          // For 1M, we'll use the sparkline data and interpolate
          newData = _interpolateData(
            coinData.sparklineData ?? widget.coin.priceHistory,
            30,
          );
          break;
        case '1Y':
          // For 1Y, we'll use the sparkline data and interpolate
          newData = _interpolateData(
            coinData.sparklineData ?? widget.coin.priceHistory,
            12,
          );
          break;
        case 'All':
          // For All time, we'll use the sparkline data and interpolate
          newData = _interpolateData(
            coinData.sparklineData ?? widget.coin.priceHistory,
            50,
          );
          break;
      }

      setState(() {
        chartData = newData;
        selectedTimeRange = timeRange;
        updatedCoin = coinData;
      });
    } catch (e) {
      // Handle error - fallback to original data
      print('Error loading chart data: $e');
      setState(() {
        chartData = widget.coin.priceHistory;
        selectedTimeRange = timeRange;
      });
    } finally {
      setState(() {
        isLoadingChart = false;
      });
    }
  }

  List<double> _interpolateData(List<double> originalData, int targetLength) {
    if (originalData.isEmpty) return originalData;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: ClipOval(
                child: (updatedCoin?.image ?? widget.coin.image).isNotEmpty
                    ? Image.network(
                        updatedCoin?.image ?? widget.coin.image,
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: _getCryptoGradient(widget.coin.symbol),
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                widget.coin.symbol.substring(0, 1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          );
                        },
                      )
                    : Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _getCryptoGradient(widget.coin.symbol),
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            widget.coin.symbol.substring(0, 1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.coin.name,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.coin.symbol,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.6),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              isFavorited ? Icons.star : Icons.star_border,
              color: isFavorited
                  ? Theme.of(context).colorScheme.tertiary
                  : Theme.of(context).colorScheme.onSurface,
            ),
            onPressed: () {
              setState(() {
                isFavorited = !isFavorited;
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Price Section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FormattedNumberText(
                    updatedCoin?.currentPrice ?? widget.coin.currentPrice,
                    isCurrency: true,
                    decimalDigits: 2,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (updatedCoin?.isPositiveChange ??
                                  widget.coin.isPositiveChange)
                              ? Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: 0.1)
                              : Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                (updatedCoin?.isPositiveChange ??
                                    widget.coin.isPositiveChange)
                                ? Theme.of(context).colorScheme.primary
                                : Colors.red,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          '${(updatedCoin?.isPositiveChange ?? widget.coin.isPositiveChange) ? '+' : ''}${(updatedCoin?.priceChangePercentage24h ?? widget.coin.priceChangePercentage24h).toStringAsFixed(2)}%',
                          style: TextStyle(
                            color:
                                (updatedCoin?.isPositiveChange ??
                                    widget.coin.isPositiveChange)
                                ? Theme.of(context).colorScheme.primary
                                : Colors.red,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Last 24h',
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.6),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Chart Section
            Container(
              height: 200,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: isLoadingChart
                  ? Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    )
                  : LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: chartData.asMap().entries.map((e) {
                              return FlSpot(
                                e.key.toDouble(),
                                double.parse(e.value.toStringAsFixed(2)),
                              );
                            }).toList(),
                            isCurved: true,
                            color: Theme.of(context).colorScheme.primary,
                            barWidth: 3,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [
                                  Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.3),
                                  Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.05),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),

            // Time Range Selector
            Container(
              margin: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: timeRanges.map((range) {
                  final isSelected = selectedTimeRange == range;
                  return GestureDetector(
                    onTap: () {
                      _loadChartData(range);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        range,
                        style: TextStyle(
                          color: isSelected
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(
                                  context,
                                ).colorScheme.onSurface.withOpacity(0.6),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Metrics Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Key Metrics',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 2.0,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    children: [
                      _buildMetricCard(
                        'Market Cap',
                        NumberFormatter.formatCurrency(
                          updatedCoin?.marketCap ?? widget.coin.marketCap,
                        ),
                      ),
                      _buildMetricCard(
                        'Volume (24h)',
                        NumberFormatter.formatCurrency(
                          updatedCoin?.totalVolume ?? widget.coin.totalVolume,
                        ),
                      ),
                      _buildMetricCard(
                        'Circulating Supply',
                        '${NumberFormatter.formatDouble(updatedCoin?.circulatingSupply ?? widget.coin.circulatingSupply, decimalDigits: 1)} ${(updatedCoin?.symbol ?? widget.coin.symbol).toUpperCase()}',
                      ),
                      _buildMetricCard(
                        'All-Time High',
                        NumberFormatter.formatCurrency(
                          updatedCoin?.ath ?? widget.coin.ath,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // News Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'News',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          // Navigate to full news page
                        },
                        child: Text(
                          'View All',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildNewsCard(
                    'Forbes • 2h ago',
                    'Bitcoin Price Suddenly Braces For A \$15.7 Trillion Fed Bombshell',
                    Icons.article_outlined,
                    const Color(0xFF666666),
                  ),
                  const SizedBox(height: 12),
                  _buildNewsCard(
                    'CoinDesk • 5h ago',
                    'Bitcoin ETF Inflows Resume, Reaching \$100M, After 7-Day Outflow Streak',
                    Icons.account_balance_wallet_outlined,
                    const Color(0xFF4A90E2),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 100), // Space for bottom navigation
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Flexible(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewsCard(
    String source,
    String headline,
    IconData icon,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  source,
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  headline,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
        ],
      ),
    );
  }

  List<Color> _getCryptoGradient(String symbol) {
    switch (symbol.toUpperCase()) {
      case 'BTC':
        return [const Color(0xFFFF8C00), const Color(0xFFFFA500)];
      case 'ETH':
        return [const Color(0xFF00BFFF), const Color(0xFF1E90FF)];
      case 'ADA':
        return [const Color(0xFF8A2BE2), const Color(0xFF9370DB)];
      case 'SOL':
        return [const Color(0xFF00FF88), const Color(0xFF32CD32)];
      default:
        return [Colors.grey, Colors.grey.shade600];
    }
  }
}
