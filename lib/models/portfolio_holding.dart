// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class PortfolioHolding {
  final String id;
  final String coinId;
  final String coinName;
  final String coinSymbol;
  final String coinImage;
  final double amount;
  final double? purchasePrice; // Optional - for P&L tracking
  final DateTime dateAdded;
  final String? notes;
  PortfolioHolding({
    required this.id,
    required this.coinId,
    required this.coinName,
    required this.coinSymbol,
    required this.coinImage,
    required this.amount,
    this.purchasePrice,
    required this.dateAdded,
    this.notes,
  });

  // Calculated properties
  double get totalValue => purchasePrice != null ? amount * purchasePrice! : 0;

  double getCurrentValue(double currentPrice) => amount * currentPrice;

  double getProfitLoss(double currentPrice) {
    if (purchasePrice == null) {
      return 0; // No P&L tracking without purchase price
    }
    return getCurrentValue(currentPrice) - totalValue;
  }

  double getProfitLossPercentage(double currentPrice) {
    if (purchasePrice == null || totalValue == 0) return 0;
    return ((getCurrentValue(currentPrice) - totalValue) / totalValue) * 100;
  }

  // Check if we can track P&L
  bool get canTrackProfitLoss => purchasePrice != null;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'coin_id': coinId,
      'coin_name': coinName,
      'coin_symbol': coinSymbol,
      'coin_image': coinImage,
      'amount': amount,
      'purchase_price': purchasePrice,
      'date_added': dateAdded.toIso8601String(),
      'notes': notes,
    };
  }

  factory PortfolioHolding.fromMap(Map<String, dynamic> map) {
    return PortfolioHolding(
      id: map['id'] as String,
      coinId: map['coin_id'] as String,
      coinName: map['coin_name'] as String,
      coinSymbol: map['coin_symbol'] as String,
      coinImage: map['coin_image'] as String,
      amount: map['amount'] as double,
      purchasePrice: map['purchase_price'] != null
          ? map['purchase_price'] as double
          : null,
      dateAdded: DateTime.parse(map['date_added'] as String),
      notes: map['notes'] != null ? map['notes'] as String : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory PortfolioHolding.fromJson(String source) =>
      PortfolioHolding.fromMap(json.decode(source) as Map<String, dynamic>);
}
