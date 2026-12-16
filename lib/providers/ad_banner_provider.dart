import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ad_banner.dart';
import '../notifiers/ad_banner_notifier.dart';

final adBannerProvider =
    AsyncNotifierProvider<AdBannerNotifier, List<AdBanner>>(() {
  return AdBannerNotifier();
});
