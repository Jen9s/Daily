import 'package:uuid/uuid.dart';

const Uuid _uuid = Uuid();

/// New client-side UUID v4 (text) for primary keys.
String newId() => _uuid.v4();

/// Current instant in UTC. All stored timestamps use this.
DateTime nowUtc() => DateTime.now().toUtc();
