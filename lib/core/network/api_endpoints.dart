import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:pos/core/di/injection_container.dart';

final class ApiEndpoints {
  ApiEndpoints._();

  static String get baseUrlAuth => dotenv.get('BASEURL_AUTH');
  static String get baseUrlPos => dotenv.get('BASEURL_POS');
  static String get baseUrlMain => dotenv.get('BASEURL_MAIN');
  static String get baseUrlLunaone => dotenv.get(
    'BASEURL_LUNAONE',
    fallback: Env.isDev
        ? 'https://dev-api.lunaone.id'
        : 'https://api.lunaone.id',
  );
  static String get appVersion => dotenv.get('APP_VERSION', fallback: '1.0.0');

  // Auth
  static const String forgotPassword = '/users/forget-password';

  // External Links
  static const String helpWhatsappUrl =
      'https://api.whatsapp.com/send?phone=6282288882300';
  static String get registerUrl => Env.isDev
      ? 'https://dev.lunapos.app/#/registration/account'
      : 'https://lunapos.app/#/registration/account';

  // POS & Sync
  static const String outlet = '/outlet';
  static const String outletInfo = '/outlet/v1/outlet-info';
  static const String posInitialData = '/pos/initial-data';
  static const String posInitialDataV2 = '/pos/initial-data/v2';
  static const String posInitialDataProduct = '/pos/initial-data/product';
  static const String posInitialDataPromo = '/pos/initial-data/promo';
  static const String syncVersion2 = '/sync/version2';
  static const String syncValidateOrder = '/sync/validate-order';

  // Main
  static const String posInvoice = '/pos/invoice';

  // LunaOne
  static const String lunaoneUpdateInvoiceNumber =
      '/pos/payment-transaction/update/invoice-number';
}
