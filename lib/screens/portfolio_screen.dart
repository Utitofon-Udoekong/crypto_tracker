import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/portfolio_holding.dart';
import '../services/portfolio_service.dart';
import '../widgets/add_holding_dialog.dart';
import '../widgets/formatted_number_text.dart';

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  double _totalBalance = 0.0;
  double _change24h = 0.0;
  List<Map<String, dynamic>> _holdings = [];
  List<double> _performanceData = [];
  String _selectedTimeRange = '1M';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPortfolioData();
  }

  Future<void> _loadPortfolioData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final totalBalance = await PortfolioService.getTotalPortfolioValue();
      final change24h = await PortfolioService.get24hChange();
      final holdings = await PortfolioService.getHoldingsWithMarketData();
      final performanceData =
          await PortfolioService.getPortfolioPerformanceData(
            _selectedTimeRange,
          );

      print('Debug: Performance data length: ${performanceData.length}');
      print('Debug: Performance data: $performanceData');
      print('Debug: Selected time range: $_selectedTimeRange');

      setState(() {
        _totalBalance = totalBalance;
        _change24h = change24h;
        _holdings = holdings;
        _performanceData = performanceData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading portfolio: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        leading: const Icon(Icons.menu, color: Colors.white),
        title: const Text(
          'My Portfolio',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: const [
          Icon(Icons.settings, color: Colors.white),
          SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00FF88)),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadPortfolioData,
              color: const Color(0xFF00FF88),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary Cards
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              'Total Balance',
                              FormattedNumberText(
                                _totalBalance,
                                isCurrency: true,
                                decimalDigits: 2,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildSummaryCard(
                              '24h Change',
                              FormattedNumberText(
                                _change24h,
                                isCurrency: true,
                                decimalDigits: 2,
                                style: TextStyle(
                                  color: _change24h >= 0
                                      ? const Color(0xFF00FF88)
                                      : Colors.red,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                _totalBalance == 0
                                    ? '0.00%'
                                    : '${_change24h >= 0 ? '+' : ''}${((_change24h / _totalBalance) * 100).toStringAsFixed(2)}%',
                                style: TextStyle(
                                  color: _change24h >= 0
                                      ? const Color(0xFF00FF88)
                                      : Colors.red,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Portfolio Performance
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Portfolio Performance',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            height: 200,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1A1A),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFF333333),
                                width: 1,
                              ),
                            ),
                            child: _performanceData.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No performance data available',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  )
                                : _performanceData.length < 2
                                ? Center(
                                    child: Text(
                                      'Insufficient data for chart (${_performanceData.length} points)',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                  )
                                : _performanceData.every((value) => value == 0)
                                ? const Center(
                                    child: Text(
                                      'No portfolio value data',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  )
                                : LineChart(
                                    LineChartData(
                                      gridData: const FlGridData(show: false),
                                      titlesData: const FlTitlesData(
                                        show: false,
                                      ),
                                      borderData: FlBorderData(show: false),
                                      lineBarsData: [
                                        LineChartBarData(
                                          spots: _performanceData
                                              .asMap()
                                              .entries
                                              .map((e) {
                                                return FlSpot(
                                                  e.key.toDouble(),
                                                  e.value,
                                                );
                                              })
                                              .toList(),
                                          isCurved: true,
                                          color: const Color(0xFF00FF88),
                                          barWidth: 3,
                                          isStrokeCapRound: true,
                                          dotData: const FlDotData(show: false),
                                          belowBarData: BarAreaData(
                                            show: true,
                                            gradient: LinearGradient(
                                              colors: [
                                                const Color(
                                                  0xFF00FF88,
                                                ).withValues(alpha: 0.3),
                                                const Color(
                                                  0xFF00FF88,
                                                ).withValues(alpha: 0.05),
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
                          const SizedBox(height: 16),
                          // Time Range Selector
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: ['1D', '1W', '1M', '1Y', 'ALL'].map((
                              range,
                            ) {
                              final isSelected = _selectedTimeRange == range;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedTimeRange = range;
                                  });
                                  _loadPortfolioData();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF00FF88)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    range,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.black
                                          : Colors.grey,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Filter and Sort Options
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildFilterButton(
                              icon: Icons.filter_list,
                              text: 'All Assets',
                              onTap: () {},
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildFilterButton(
                              icon: Icons.sort,
                              text: 'Sort by Value',
                              onTap: () {},
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Holdings List
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your Holdings',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _holdings.isEmpty
                              ? Container(
                                  padding: const EdgeInsets.all(32),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1A1A1A),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFF333333),
                                      width: 1,
                                    ),
                                  ),
                                  child: const Column(
                                    children: [
                                      Icon(
                                        Icons.account_balance_wallet_outlined,
                                        size: 64,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 16),
                                      Text(
                                        'No holdings yet',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Add your first crypto holding to start tracking your portfolio',
                                        style: TextStyle(color: Colors.grey),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _holdings.length,
                                  itemBuilder: (context, index) {
                                    final holdingData = _holdings[index];
                                    final holding =
                                        holdingData['holding']
                                            as PortfolioHolding;
                                    final currentValue =
                                        holdingData['currentValue'] as double;
                                    final profitLoss =
                                        holdingData['profitLoss'] as double;
                                    final profitLossPercentage =
                                        holdingData['profitLossPercentage']
                                            as double;

                                    return _buildHoldingCard(
                                      holding,
                                      currentValue,
                                      profitLoss,
                                      profitLossPercentage,
                                    );
                                  },
                                ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 100), // Space for FAB
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddHoldingDialog,
        backgroundColor: const Color(0xFF00FF88),
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  Widget _buildSummaryCard(String title, Widget value, {Widget? subtitle}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF333333), width: 1),
      ),
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (subtitle == null)
            Text(
              title,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          if (subtitle != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle,
              ],
            ),
          value,
        ],
      ),
    );
  }

  Widget _buildFilterButton({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF333333), width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.grey, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHoldingCard(
    PortfolioHolding holding,
    double currentValue,
    double profitLoss,
    double profitLossPercentage,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF333333), width: 1),
      ),
      child: Row(
        children: [
          // Coin Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF333333), width: 1),
            ),
            child: ClipOval(
              child: holding.coinImage.isNotEmpty
                  ? Image.network(
                      holding.coinImage,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          decoration: const BoxDecoration(
                            color: Colors.grey,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              holding.coinSymbol.substring(0, 1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  : Container(
                      decoration: const BoxDecoration(
                        color: Colors.grey,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          holding.coinSymbol.substring(0, 1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 16),

          // Coin Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  holding.coinName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${holding.amount.toStringAsFixed(2)} ${holding.coinSymbol.toUpperCase()}',
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ],
            ),
          ),

          // Value and Performance
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FormattedNumberText(
                currentValue,
                isCurrency: true,
                decimalDigits: 2,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (holding.canTrackProfitLoss) ...[
                    Icon(
                      profitLoss >= 0 ? Icons.trending_up : Icons.trending_down,
                      color: profitLoss >= 0
                          ? const Color(0xFF00FF88)
                          : Colors.red,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${profitLossPercentage >= 0 ? '+' : ''}${profitLossPercentage.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: profitLoss >= 0
                            ? const Color(0xFF00FF88)
                            : Colors.red,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ] else ...[
                    Icon(Icons.track_changes, color: Colors.grey, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'No P&L data',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showAddHoldingDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const AddHoldingDialog(),
    );

    if (result == true) {
      _loadPortfolioData();
    }
  }
}
