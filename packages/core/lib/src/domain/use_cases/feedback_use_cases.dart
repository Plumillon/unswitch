import '../repositories/feedback_repository.dart';
import 'use_case.dart';

class GetPromptNotingUseCase extends FutureUseCase<void, bool> {
  final FeedbackRepository _feedbackRepository;

  GetPromptNotingUseCase(super._logger, this._feedbackRepository);

  @override
  Future<bool> call({required void param}) =>
      _feedbackRepository.isNotingPrompts();
}

/// Returns the resulting state.
class SetPromptNotingUseCase extends FutureUseCase<bool, bool> {
  final FeedbackRepository _feedbackRepository;

  SetPromptNotingUseCase(super._logger, this._feedbackRepository);

  @override
  Future<bool> call({required bool param}) async {
    await _feedbackRepository.setNotingPrompts(param);
    return _feedbackRepository.isNotingPrompts();
  }
}

/// Writes the report and shows it; returns its path.
class CreateFeedbackReportUseCase extends FutureUseCase<String, String> {
  final FeedbackRepository _feedbackRepository;

  CreateFeedbackReportUseCase(super._logger, this._feedbackRepository);

  @override
  Future<String> call({required String param}) async {
    final path = await _feedbackRepository.createReport(param.trim());
    await _feedbackRepository.reveal(path);
    return path;
  }
}
