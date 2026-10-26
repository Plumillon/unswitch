import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/mappers/mapper.dart';

/// A session key to the marker file that says it waits for a decision. Hashed:
/// session keys come from agents and may hold characters a file name cannot.
class PendingDecisionMapper implements FromMapper<String, String> {
  static const String folder = 'pending';

  const PendingDecisionMapper();

  @override
  String mapFrom(String from) =>
      '$folder/${sha256.convert(utf8.encode(from)).toString().substring(0, 32)}';
}
