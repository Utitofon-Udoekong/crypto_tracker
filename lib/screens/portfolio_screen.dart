import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/portfolio_holding.dart';
import '../services/portfolio_service.dart';
import '../widgets/add_holding_dialog.dart';
import '../widgets/formatted_number_text.dart';
import 'settings_screen.dart';

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  double _totalBalance = 0.0;
  double _portfolioChange = 0.0;
  List<Map<String, dynamic>> _holdings = [];
  List<Map<String, dynamic>> _filteredHoldings = [];
  List<double> _performanceData = [];
  String _selectedTimeRange = '1D';
  String _effectiveTimeRange = '1D';
  String _selectedFilter = 'All Assets';
  String _selectedSort = 'Sort by Value';
  bool _isLoading = true;
  List<String> _validTimeRanges = ['1D', '1W', '1M', '1Y', 'ALL'];

  // Filter options
  final List<String> _filterOptions = [
    'All Assets',
    'Profitable',
    'Loss Making',
    'Top Performers',
  ];

  // Sort options
  final List<String> _sortOptions = [
    'Sort by Value',
    'Sort by P&L',
    'Sort by % Change',
    'Sort by Name',
    'Sort by Date Added',
  ];

  @override
  void initState() {
    super.initState();
    _loadPortfolioData();
  }

  // Apply filters and sorting to holdings
  List<Map<String, dynamic>> _applyFiltersAndSort(
    List<Map<String, dynamic>> holdings,
  ) {
    List<Map<String, dynamic>> filtered = List.from(holdings);

    // Apply filter
    switch (_selectedFilter) {
      case 'Profitable':
        filtered = filtered.where((holding) {
          final profitLoss = holding['profitLoss'] as double;
          return profitLoss > 0;
        }).toList();
        break;
      case 'Loss Making':
        filtered = filtered.where((holding) {
          final profitLoss = holding['profitLoss'] as double;
          return profitLoss < 0;
        }).toList();
        break;
      case 'Top Performers':
        filtered = filtered.where((holding) {
          final profitLossPercentage =
              holding['profitLossPercentage'] as double;
          return profitLossPercentage > 10; // Top performers with >10% gain
        }).toList();
        break;
      case 'All Assets':
      default:
        // No filtering
        break;
    }

    // Apply sorting
    switch (_selectedSort) {
      case 'Sort by Value':
        filtered.sort((a, b) {
          final valueA = a['currentValue'] as double;
          final valueB = b['currentValue'] as double;
          return valueB.compareTo(valueA); // Descending
        });
        break;
      case 'Sort by P&L':
        filtered.sort((a, b) {
          final pnlA = a['profitLoss'] as double;
          final pnlB = b['profitLoss'] as double;
          return pnlB.compareTo(pnlA); // Descending
        });
        break;
      case 'Sort by % Change':
        filtered.sort((a, b) {
          final changeA = a['profitLossPercentage'] as double;
          final changeB = b['profitLossPercentage'] as double;
          return changeB.compareTo(changeA); // Descending
        });
        break;
      case 'Sort by Name':
        filtered.sort((a, b) {
          final holdingA = a['holding'] as PortfolioHolding;
          final holdingB = b['holding'] as PortfolioHolding;
          return holdingA.coinName.compareTo(holdingB.coinName);
        });
        break;
      case 'Sort by Date Added':
        filtered.sort((a, b) {
          final holdingA = a['holding'] as PortfolioHolding;
          final holdingB = b['holding'] as PortfolioHolding;
          return holdingB.dateAdded.compareTo(
            holdingA.dateAdded,
          ); // Descending (newest first)
        });
        break;
    }

    return filtered;
  }

  // Show filter options
  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filter Holdings',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ..._filterOptions.map(
              (option) => ListTile(
                title: Text(
                  option,
                  style: TextStyle(
                    color: _selectedFilter == option
                        ? const Color(0xFF00FF88)
                        : Colors.white,
                    fontWeight: _selectedFilter == option
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  setState(() {
                    _selectedFilter = option;
                    _filteredHoldings = _applyFiltersAndSort(_holdings);
                  });
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Show sort options
  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sort Holdings',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ..._sortOptions.map(
              (option) => ListTile(
                title: Text(
                  option,
                  style: TextStyle(
                    color: _selectedSort == option
                        ? const Color(0xFF00FF88)
                        : Colors.white,
                    fontWeight: _selectedSort == option
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  setState(() {
                    _selectedSort = option;
                    _filteredHoldings = _applyFiltersAndSort(_holdings);
                  });
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadPortfolioData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final totalBalance = await PortfolioService.getTotalPortfolioValue();
      final portfolioChange = await PortfolioService.getPortfolioChange(
        _selectedTimeRange,
      );
      final holdings = await PortfolioService.getHoldingsWithMarketData();
      final performanceData =
          await PortfolioService.getPortfolioPerformanceData(
            _selectedTimeRange,
          );

      // Calculate valid time ranges and effective time range
      List<String> validTimeRanges = PortfolioService.getValidTimeRanges(
        holdings,
      );
      String effectiveTimeRange = _selectedTimeRange;

      // If current selection is not valid, select the first valid option
      if (!validTimeRanges.contains(_selectedTimeRange)) {
        _selectedTimeRange = validTimeRanges.first;
      }

      if (holdings.isNotEmpty) {
        // Find the earliest holding date
        DateTime earliestDate = DateTime.now();
        for (final holdingData in holdings) {
          final holding = holdingData['holding'] as PortfolioHolding;
          if (holding.dateAdded.isBefore(earliestDate)) {
            earliestDate = holding.dateAdded;
          }
        }
        effectiveTimeRange = PortfolioService.getEffectiveTimeRange(
          _selectedTimeRange,
          earliestDate,
        );
      }

      print('Debug: Performance data length: ${performanceData.length}');
      print('Debug: Performance data: $performanceData');
      print('Debug: Selected time range: $_selectedTimeRange');
      print('Debug: Effective time range: $effectiveTimeRange');

      setState(() {
        _totalBalance = totalBalance;
        _portfolioChange = portfolioChange;
        _holdings = holdings;
        _filteredHoldings = _applyFiltersAndSort(holdings);
        _performanceData = performanceData;
        _effectiveTimeRange = effectiveTimeRange;
        _validTimeRanges = validTimeRanges;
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
      appBar: AppBar(
        leading: const Icon(Icons.menu),
        title: const Text(
          'My Portfolio',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadPortfolioData,
              color: Theme.of(context).colorScheme.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary Cards
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        spacing: 16,
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              'Total Balance',
                              FormattedNumberText(
                                _totalBalance,
                                isCurrency: true,
                                decimalDigits: 2,
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _buildSummaryCard(
                              '$_effectiveTimeRange Change',
                              FormattedNumberText(
                                _portfolioChange,
                                isCurrency: true,
                                decimalDigits: 2,
                                style: TextStyle(
                                  color: _portfolioChange >= 0
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.red,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                _totalBalance == 0
                                    ? '0.00%'
                                    : '${_portfolioChange >= 0 ? '+' : ''}${((_portfolioChange / _totalBalance) * 100).toStringAsFixed(2)}%',
                                style: TextStyle(
                                  color: _portfolioChange >= 0
                                      ? Theme.of(context).colorScheme.primary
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
                          Text(
                            'Portfolio Performance',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            height: 200,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardTheme.color,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outline.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            child: _performanceData.isEmpty
                                ? Center(
                                    child: Text(
                                      'No performance data available',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.6),
                                      ),
                                    ),
                                  )
                                : _performanceData.length < 2
                                ? Center(
                                    child: Text(
                                      'Insufficient data for chart (${_performanceData.length} points)',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.6),
                                      ),
                                    ),
                                  )
                                : _performanceData.every((value) => value == 0)
                                ? Center(
                                    child: Text(
                                      'No portfolio value data',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.6),
                                      ),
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
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          barWidth: 3,
                                          isStrokeCapRound: true,
                                          dotData: const FlDotData(show: false),
                                          belowBarData: BarAreaData(
                                            show: true,
                                            gradient: LinearGradient(
                                              colors: [
                                                Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                    .withOpacity(0.3),
                                                Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                    .withOpacity(0.05),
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
                              final isValid = _validTimeRanges.contains(range);
                              return GestureDetector(
                                onTap: isValid
                                    ? () {
                                        setState(() {
                                          _selectedTimeRange = range;
                                        });
                                        _loadPortfolioData();
                                      }
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : isValid
                                        ? Colors.transparent
                                        : Theme.of(context).colorScheme.surface
                                              .withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(20),
                                    border: isValid
                                        ? Border.all(
                                            color: isSelected
                                                ? Theme.of(
                                                    context,
                                                  ).colorScheme.primary
                                                : Theme.of(context)
                                                      .colorScheme
                                                      .outline
                                                      .withOpacity(0.3),
                                            width: 1,
                                          )
                                        : null,
                                  ),
                                  child: Text(
                                    range,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Theme.of(
                                              context,
                                            ).colorScheme.onPrimary
                                          : isValid
                                          ? Theme.of(
                                              context,
                                            ).colorScheme.onSurface
                                          : Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withOpacity(0.5),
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
                              text: _selectedFilter,
                              onTap: () => _showFilterOptions(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildFilterButton(
                              icon: Icons.sort,
                              text: _selectedSort,
                              onTap: () => _showSortOptions(),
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
                          Text(
                            'Your Holdings',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          _filteredHoldings.isEmpty
                              ? Container(
                                  padding: const EdgeInsets.all(32),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardTheme.color,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.outline.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.account_balance_wallet_outlined,
                                        size: 64,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.5),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No holdings yet',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Add your first crypto holding to start tracking your portfolio',
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withOpacity(0.6),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _filteredHoldings.length,
                                  itemBuilder: (context, index) {
                                    final holdingData =
                                        _filteredHoldings[index];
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
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Icon(Icons.add, color: Theme.of(context).colorScheme.onPrimary),
      ),
    );
  }

  Widget _buildSummaryCard(String title, Widget value, {Widget? subtitle}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (subtitle == null)
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontWeight: FontWeight.w500,
              ),
            ),
          if (subtitle != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.6),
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
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              size: 20,
            ),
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
    return GestureDetector(
      onTap: () => _editHolding(holding),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Coin Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                  width: 1,
                ),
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
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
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
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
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
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${holding.amount.toStringAsFixed(2)} ${holding.coinSymbol.toUpperCase()}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                    ),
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
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (holding.canTrackProfitLoss) ...[
                      Icon(
                        profitLoss >= 0
                            ? Icons.trending_up
                            : Icons.trending_down,
                        color: profitLoss >= 0
                            ? Theme.of(context).colorScheme.primary
                            : Colors.red,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${profitLossPercentage >= 0 ? '+' : ''}${profitLossPercentage.toStringAsFixed(2)}%',
                        style: TextStyle(
                          color: profitLoss >= 0
                              ? Theme.of(context).colorScheme.primary
                              : Colors.red,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ] else ...[
                      Icon(
                        Icons.edit,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Add purchase price',
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.6),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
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

  Future<void> _editHolding(PortfolioHolding holding) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AddHoldingDialog(existingHolding: holding),
    );

    if (result == true) {
      _loadPortfolioData();
    }
  }
}
