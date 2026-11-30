/// Tüm API özelliklerinin ana listesi.
import 'features_art.dart';
import 'features_crypto.dart';
import 'features_food.dart';
import 'features_fun.dart';
import 'features_info.dart';
import 'features_misc.dart';
import 'features_space.dart';
import 'features_tech.dart';
import 'features_weather.dart';
import 'models.dart';

final List<ApiFeature> kAllFeatures = [
  ...cryptoFeatures,
  ...weatherFeatures,
  ...funFeatures,
  ...infoFeatures,
  ...techFeatures,
  ...foodFeatures,
  ...spaceFeatures,
  ...artFeatures,
  ...miscFeatures,
];
