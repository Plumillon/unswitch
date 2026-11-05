import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/use_case_providers.dart';
import 'states/feedback_state.dart';

final feedbackNotifierProvider =
    NotifierProvider<FeedbackNotifier, FeedbackState>(FeedbackNotifier.new);

/// A report file the person sends to the developer themselves.
class FeedbackNotifier extends Notifier<FeedbackState> {
  @override
  FeedbackState build() {
    Future.microtask(_load);
    return const FeedbackState();
  }

  Future<void> _load() async {
    try {
      final noting = await ref
          .read(getPromptNotingUseCaseProvider)
          .execute(param: null);
      state = state.copyWith(noting: noting);
    } catch (_) {
      state = state.copyWith(noting: false);
    }
  }

  Future<void> setNoting(bool on) async {
    state = state.copyWith(busy: true);
    try {
      final noting = await ref
          .read(setPromptNotingUseCaseProvider)
          .execute(param: on);
      state = state.copyWith(noting: noting, busy: false);
    } catch (_) {
      state = state.copyWith(busy: false);
    }
  }

  Future<void> createReport(String feedback) async {
    state = state.copyWith(busy: true, failed: false);
    try {
      final path = await ref
          .read(createFeedbackReportUseCaseProvider)
          .execute(param: feedback);
      state = state.copyWith(busy: false, savedPath: path);
    } catch (_) {
      state = state.copyWith(busy: false, failed: true);
    }
  }
}
