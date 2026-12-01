import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../notifiers/testimonial_notifier.dart';
import '../models/testimonial.dart';

final testimonialProvider =
    AsyncNotifierProvider<TestimonialNotifier, List<Testimonial>>(() {
  return TestimonialNotifier();
});