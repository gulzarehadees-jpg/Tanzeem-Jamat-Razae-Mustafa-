import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads a Firestore timestamp field as a DateTime (null while the
/// server time is still pending).
DateTime? timeOf(Map<String, dynamic> data, String key) {
  final value = data[key];
  return value is Timestamp ? value.toDate() : null;
}

/// Short Hinglish-friendly "time ago" text.
String timeAgo(DateTime? time) {
  if (time == null) return 'abhi';
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'abhi';
  if (diff.inMinutes < 60) return '${diff.inMinutes} minute pehle';
  if (diff.inHours < 24) return '${diff.inHours} ghante pehle';
  if (diff.inDays < 7) return '${diff.inDays} din pehle';
  return '${time.day}/${time.month}/${time.year}';
}

/// Newest first; items without a time yet go to the top (they are just posted).
int newestFirst(DateTime? a, DateTime? b) {
  if (a == null && b == null) return 0;
  if (a == null) return -1;
  if (b == null) return 1;
  return b.compareTo(a);
}
