/// Domain of the Unswitch: canonical events, metrics and use cases.
/// Agent-agnostic: nothing here names a specific agent.
library;

export 'src/domain/clock.dart';
export 'src/domain/entities/agent_connection_entity.dart';
export 'src/domain/entities/agent_capabilities_entity.dart';
export 'src/domain/entities/agent_event_entity.dart';
export 'src/domain/entities/agent_signal_entity.dart';
export 'src/domain/entities/daily_report_entity.dart';
export 'src/domain/entities/event_type.dart';
export 'src/domain/entities/fatigue_entry_entity.dart';
export 'src/domain/entities/metric_result_entity.dart';
export 'src/domain/entities/pace_entity.dart';
export 'src/domain/entities/waiting_session_entity.dart';
export 'src/domain/exceptions/agent_exception.dart';
export 'src/domain/exceptions/connection_exception.dart';
export 'src/domain/exceptions/fatigue_exception.dart';
export 'src/domain/logger.dart';
export 'src/domain/metrics/attention_metrics.dart';
export 'src/domain/metrics/daily_report_builder.dart';
export 'src/domain/metrics/session_span.dart';
export 'src/domain/metrics/session_tracker.dart';
export 'src/domain/repositories/agent_capabilities_repository.dart';
export 'src/domain/repositories/agent_connection_repository.dart';
export 'src/domain/repositories/agent_signal_repository.dart';
export 'src/domain/repositories/event_repository.dart';
export 'src/domain/repositories/fatigue_repository.dart';
export 'src/domain/repositories/login_item_repository.dart';
export 'src/domain/repositories/pending_decision_repository.dart';
export 'src/domain/use_cases/agent_connection_use_cases.dart';
export 'src/domain/use_cases/build_daily_reports_use_case.dart';
export 'src/domain/use_cases/launch_at_login_use_cases.dart';
export 'src/domain/use_cases/record_agent_signal_use_case.dart';
export 'src/domain/use_cases/record_fatigue_use_case.dart';
export 'src/domain/use_cases/use_case.dart';
export 'src/domain/use_cases/watch_today_pace_use_case.dart';
export 'src/domain/use_cases/watch_waiting_queue_use_case.dart';
