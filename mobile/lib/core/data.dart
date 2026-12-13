import 'dart:math';

Map<String, dynamic> asMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> asList(dynamic v) {
  if (v is! List) return <Map<String, dynamic>>[];
  return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}

double numOf(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? 0;
}

int intOf(dynamic v, [int fallback = 0]) {
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? fallback;
}

String strOf(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  final s = v.toString();
  return s.isEmpty ? fallback : s;
}

bool boolOf(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v == 'true' || v == 1) return true;
  if (v == 'false' || v == 0) return false;
  return fallback;
}

String fmtVic(num value, {int dp = 2}) {
  final n = value.toDouble();
  final fixed = n.toStringAsFixed(dp);
  if (fixed.endsWith('.00')) return n.toStringAsFixed(0);
  if (fixed.endsWith('0')) return fixed.substring(0, fixed.length - 1);
  return fixed;
}

String fmtNum(num value, {int dp = 1}) => value.toDouble().toStringAsFixed(dp);

String initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'B';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

String timeAgo(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final at = DateTime.tryParse(iso);
  if (at == null) return '';
  final diff = DateTime.now().difference(at);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${at.day} ${_months[at.month - 1]}';
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String shortDate(String? iso) {
  final at = DateTime.tryParse(iso ?? '');
  if (at == null) return '';
  return '${at.day} ${_months[at.month - 1]}';
}

String trustTier(int score) {
  if (score >= 85) return 'Verified+';
  if (score >= 70) return 'Trusted';
  if (score >= 50) return 'Reliable';
  if (score >= 30) return 'Basic';
  return 'New';
}

String trustHint(int score) {
  if (score >= 85) {
    return 'Priority cashback, instant checks, and community moderator rights.';
  }
  if (score >= 70) {
    return 'Higher cashback limits and faster verification checks.';
  }
  if (score >= 50) {
    return '${max(0, 70 - score)} points to Trusted: higher cashback limits and faster checks.';
  }
  if (score >= 30) {
    return '${max(0, 50 - score)} points to Reliable: unlock faster manual review.';
  }
  return 'Verify your identity and log your first action to level up.';
}

String pathwayLabel(int pathway) {
  switch (pathway) {
    case 1:
      return 'Circular repair';
    case 2:
      return 'Zero-packaging refill';
    case 3:
      return 'Low-carbon commute';
    case 4:
      return 'Energy reduction';
    case 5:
      return 'Hazard report';
    case 6:
      return 'Surplus food rescue';
    case 7:
      return 'Verified recycling';
    default:
      return 'Climate action';
  }
}

String pathwayKey(int pathway) {
  switch (pathway) {
    case 1:
      return 'repair';
    case 2:
      return 'refill';
    case 3:
      return 'commute';
    case 4:
      return 'energy';
    case 5:
      return 'hazard';
    case 6:
      return 'food';
    case 7:
      return 'recycle';
    default:
      return 'general';
  }
}

String tagLabel(String tag) {
  if (tag.isEmpty) return 'General';
  return tag[0].toUpperCase() + tag.substring(1);
}
