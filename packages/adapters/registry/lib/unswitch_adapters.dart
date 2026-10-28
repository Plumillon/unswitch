/// Every agent Unswitch understands. Adding an agent is one line here.
library;

import 'package:unswitch_claude_code/unswitch_claude_code.dart';
import 'package:unswitch_codex/unswitch_codex.dart';
import 'package:unswitch_cursor/unswitch_cursor.dart';
import 'package:unswitch_core/adapter.dart';

const List<AgentAdapter> registeredAdapters = [
  ClaudeCodeAdapter(),
  CodexAdapter(),
  CursorAdapter(),
];

/// How Unswitch connects to each agent that supports it.
const List<AgentConnector> registeredConnectors = [
  ClaudeCodeConnector(),
  CodexConnector(),
  CursorConnector(),
];
