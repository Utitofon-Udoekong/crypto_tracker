class CryptoCoin {
  final String id;
  final String name;
  final String symbol;
  final String image;
  final double currentPrice;
  final double marketCap;
  final int marketCapRank;
  final double totalVolume;
  final double high24h;
  final double low24h;
  final double priceChange24h;
  final double priceChangePercentage24h;
  final double priceChangePercentage7d;
  final double priceChangePercentage14d;
  final double priceChangePercentage30d;
  final double priceChangePercentage60d;
  final double priceChangePercentage200d;
  final double priceChangePercentage1y;
  final double marketCapChange24h;
  final double marketCapChangePercentage24h;
  final double circulatingSupply;
  final double totalSupply;
  final double? maxSupply;
  final double ath;
  final double athChangePercentage;
  final String athDate;
  final double atl;
  final double atlChangePercentage;
  final String atlDate;
  final String lastUpdated;
  final List<double>? sparklineData;

  CryptoCoin({
    required this.id,
    required this.name,
    required this.symbol,
    required this.image,
    required this.currentPrice,
    required this.marketCap,
    required this.marketCapRank,
    required this.totalVolume,
    required this.high24h,
    required this.low24h,
    required this.priceChange24h,
    required this.priceChangePercentage24h,
    required this.priceChangePercentage7d,
    required this.priceChangePercentage14d,
    required this.priceChangePercentage30d,
    required this.priceChangePercentage60d,
    required this.priceChangePercentage200d,
    required this.priceChangePercentage1y,
    required this.marketCapChange24h,
    required this.marketCapChangePercentage24h,
    required this.circulatingSupply,
    required this.totalSupply,
    this.maxSupply,
    required this.ath,
    required this.athChangePercentage,
    required this.athDate,
    required this.atl,
    required this.atlChangePercentage,
    required this.atlDate,
    required this.lastUpdated,
    this.sparklineData,
  });

  // Legacy getters for backward compatibility
  double get price => currentPrice;
  double get changePercent => priceChangePercentage24h;
  List<double> get priceHistory => sparklineData ?? [];

  bool get isPositiveChange => priceChangePercentage24h >= 0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'symbol': symbol,
    'image': image,
    'current_price': currentPrice,
    'market_cap': marketCap,
    'market_cap_rank': marketCapRank,
    'total_volume': totalVolume,
    'high_24h': high24h,
    'low_24h': low24h,
    'price_change_24h': priceChange24h,
    'price_change_percentage_24h': priceChangePercentage24h,
    'price_change_percentage_7d': priceChangePercentage7d,
    'price_change_percentage_14d': priceChangePercentage14d,
    'price_change_percentage_30d': priceChangePercentage30d,
    'price_change_percentage_60d': priceChangePercentage60d,
    'price_change_percentage_200d': priceChangePercentage200d,
    'price_change_percentage_1y': priceChangePercentage1y,
    'market_cap_change_24h': marketCapChange24h,
    'market_cap_change_percentage_24h': marketCapChangePercentage24h,
    'circulating_supply': circulatingSupply,
    'total_supply': totalSupply,
    'max_supply': maxSupply,
    'ath': ath,
    'ath_change_percentage': athChangePercentage,
    'ath_date': athDate,
    'atl': atl,
    'atl_change_percentage': atlChangePercentage,
    'atl_date': atlDate,
    'last_updated': lastUpdated,
    'sparkline_in_7d': sparklineData != null ? {'price': sparklineData} : null,
  };

  factory CryptoCoin.fromJson(Map<String, dynamic> json) {
    return CryptoCoin(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      symbol: json['symbol'] ?? '',
      image: json['image'] ?? '',
      currentPrice: (json['current_price'] ?? 0).toDouble(),
      marketCap: (json['market_cap'] ?? 0).toDouble(),
      marketCapRank: json['market_cap_rank'] ?? 0,
      totalVolume: (json['total_volume'] ?? 0).toDouble(),
      high24h: (json['high_24h'] ?? 0).toDouble(),
      low24h: (json['low_24h'] ?? 0).toDouble(),
      priceChange24h: (json['price_change_24h'] ?? 0).toDouble(),
      priceChangePercentage24h: (json['price_change_percentage_24h'] ?? 0)
          .toDouble(),
      priceChangePercentage7d: (json['price_change_percentage_7d'] ?? 0)
          .toDouble(),
      priceChangePercentage14d: (json['price_change_percentage_14d'] ?? 0)
          .toDouble(),
      priceChangePercentage30d: (json['price_change_percentage_30d'] ?? 0)
          .toDouble(),
      priceChangePercentage60d: (json['price_change_percentage_60d'] ?? 0)
          .toDouble(),
      priceChangePercentage200d: (json['price_change_percentage_200d'] ?? 0)
          .toDouble(),
      priceChangePercentage1y: (json['price_change_percentage_1y'] ?? 0)
          .toDouble(),
      marketCapChange24h: (json['market_cap_change_24h'] ?? 0).toDouble(),
      marketCapChangePercentage24h:
          (json['market_cap_change_percentage_24h'] ?? 0).toDouble(),
      circulatingSupply: (json['circulating_supply'] ?? 0).toDouble(),
      totalSupply: (json['total_supply'] ?? 0).toDouble(),
      maxSupply: json['max_supply']?.toDouble(),
      ath: (json['ath'] ?? 0).toDouble(),
      athChangePercentage: (json['ath_change_percentage'] ?? 0).toDouble(),
      athDate: json['ath_date'] ?? '',
      atl: (json['atl'] ?? 0).toDouble(),
      atlChangePercentage: (json['atl_change_percentage'] ?? 0).toDouble(),
      atlDate: json['atl_date'] ?? '',
      lastUpdated: json['last_updated'] ?? '',
      sparklineData: json['sparkline_in_7d'] != null
          ? List<double>.from(json['sparkline_in_7d']['price'] ?? [])
          : null,
    );
  }

  factory CryptoCoin.fromDetailJson(Map<String, dynamic> json) {
    final marketData = json['market_data'] ?? {};
    final sparkline = json['sparkline_in_7d'] ?? {};

    // Debug sparkline data
    print('Debug: Raw sparkline data for ${json['id']}: $sparkline');
    if (sparkline['price'] != null) {
      print('Debug: Sparkline price data length: ${sparkline['price'].length}');
      print(
        'Debug: First few sparkline values: ${sparkline['price'].take(5).toList()}',
      );
    }

    return CryptoCoin(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      symbol: json['symbol'] ?? '',
      image: json['image']?['large'] ?? '',
      currentPrice: (marketData['current_price']?['usd'] ?? 0).toDouble(),
      marketCap: (marketData['market_cap']?['usd'] ?? 0).toDouble(),
      marketCapRank: marketData['market_cap_rank'] ?? 0,
      totalVolume: (marketData['total_volume']?['usd'] ?? 0).toDouble(),
      high24h: (marketData['high_24h']?['usd'] ?? 0).toDouble(),
      low24h: (marketData['low_24h']?['usd'] ?? 0).toDouble(),
      priceChange24h: (marketData['price_change_24h'] ?? 0).toDouble(),
      priceChangePercentage24h: (marketData['price_change_percentage_24h'] ?? 0)
          .toDouble(),
      priceChangePercentage7d: (marketData['price_change_percentage_7d'] ?? 0)
          .toDouble(),
      priceChangePercentage14d: (marketData['price_change_percentage_14d'] ?? 0)
          .toDouble(),
      priceChangePercentage30d: (marketData['price_change_percentage_30d'] ?? 0)
          .toDouble(),
      priceChangePercentage60d: (marketData['price_change_percentage_60d'] ?? 0)
          .toDouble(),
      priceChangePercentage200d:
          (marketData['price_change_percentage_200d'] ?? 0).toDouble(),
      priceChangePercentage1y: (marketData['price_change_percentage_1y'] ?? 0)
          .toDouble(),
      marketCapChange24h: (marketData['market_cap_change_24h'] ?? 0).toDouble(),
      marketCapChangePercentage24h:
          (marketData['market_cap_change_percentage_24h'] ?? 0).toDouble(),
      circulatingSupply: (marketData['circulating_supply'] ?? 0).toDouble(),
      totalSupply: (marketData['total_supply'] ?? 0).toDouble(),
      maxSupply: marketData['max_supply']?.toDouble(),
      ath: (marketData['ath']?['usd'] ?? 0).toDouble(),
      athChangePercentage: (marketData['ath_change_percentage']?['usd'] ?? 0)
          .toDouble(),
      athDate: marketData['ath_date']?['usd'] ?? '',
      atl: (marketData['atl']?['usd'] ?? 0).toDouble(),
      atlChangePercentage: (marketData['atl_change_percentage']?['usd'] ?? 0)
          .toDouble(),
      atlDate: marketData['atl_date']?['usd'] ?? '',
      lastUpdated: marketData['last_updated'] ?? '',
      sparklineData: sparkline['price'] != null
          ? List<double>.from(sparkline['price'])
          : null,
    );
  }
}
