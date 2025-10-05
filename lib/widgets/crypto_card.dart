import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:animations/animations.dart';
import '../models/crypto_coin.dart';
import '../screens/crypto_detail_screen.dart';
import '../widgets/formatted_number_text.dart';

class CryptoCard extends StatelessWidget {
  final CryptoCoin coin;

  const CryptoCard({super.key, required this.coin});

  @override
  Widget build(BuildContext context) {
    return OpenContainer<bool>(
      transitionType: ContainerTransitionType.fade,
      transitionDuration: const Duration(milliseconds: 600),
      openBuilder: (context, _) => CryptoDetailScreen(coin: coin),
      closedBuilder: (context, openContainer) =>
          _buildCardContent(context, openContainer),
    );
  }

  Widget _buildCardContent(BuildContext context, VoidCallback openContainer) {
    return GestureDetector(
      onTap: openContainer,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Crypto icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: ClipOval(
                    child: coin.image.isNotEmpty
                        ? Image.network(
                            coin.image,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: _getCryptoColor(
                                    coin.symbol,
                                  ).withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    coin.symbol.substring(0, 1),
                                    style: TextStyle(
                                      color: _getCryptoColor(coin.symbol),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              );
                            },
                          )
                        : Container(
                            decoration: BoxDecoration(
                              color: _getCryptoColor(
                                coin.symbol,
                              ).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                coin.symbol.substring(0, 1),
                                style: TextStyle(
                                  color: _getCryptoColor(coin.symbol),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                // Crypto name and symbol
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        coin.name,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        coin.symbol,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.6),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                // Price and change
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FormattedNumberText(
                      coin.price,
                      isCurrency: true,
                      decimalDigits: 2,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: coin.isPositiveChange
                            ? Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: 0.1)
                            : Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: coin.isPositiveChange
                              ? Theme.of(context).colorScheme.primary
                              : Colors.red,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '${coin.isPositiveChange ? '+' : ''}${coin.changePercent.toStringAsFixed(2)}%',
                        style: TextStyle(
                          color: coin.isPositiveChange
                              ? Theme.of(context).colorScheme.primary
                              : Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Mini chart
            SizedBox(
              height: 40,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: coin.priceHistory.asMap().entries.map((e) {
                        return FlSpot(
                          e.key.toDouble(),
                          double.parse(e.value.toStringAsFixed(2)),
                        );
                      }).toList(),
                      isCurved: true,
                      color: coin.isPositiveChange
                          ? Theme.of(context).colorScheme.primary
                          : Colors.red,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: coin.isPositiveChange
                              ? [
                                  Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.3),
                                  Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.05),
                                ]
                              : [
                                  Colors.red.withValues(alpha: 0.3),
                                  Colors.red.withValues(alpha: 0.05),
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
          ],
        ),
      ),
    );
  }

  Color _getCryptoColor(String symbol) {
    switch (symbol.toUpperCase()) {
      case 'BTC':
        return const Color(0xFFFF8C00); // Neon orange
      case 'ETH':
        return const Color(0xFF00BFFF); // Neon blue
      case 'ADA':
        return const Color(0xFF8A2BE2); // Neon purple
      case 'SOL':
        return const Color(0xFF00FF88); // Neon green
      default:
        return Colors.grey;
    }
  }
}
