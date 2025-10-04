import '../database/database_helper.dart';
import '../services/portfolio_service.dart';
import '../services/crypto_api_service.dart';

Future<void> initDatabase() async {
  // Initialize database helper
  await DatabaseHelper.init();

  // Initialize services
  await Future.wait([PortfolioService.init(), CryptoApiService.init()]);
}
