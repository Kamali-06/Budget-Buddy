import 'package:flutter/services.dart';

class PlatformSms {
  static const _channel = MethodChannel('com.example.budget_buddy/sms');

  static Future<bool> ensurePermission() async {
    final ok = await _channel.invokeMethod<bool>('ensurePermission');
    return ok ?? false;
  }

  static Future<List<SmsEntry>> recentSms({int count = 30}) async {
    final raw = await _channel.invokeMethod<List<dynamic>>('recentSms', {
      'count': count,
    });
    final list = (raw ?? [])
        .whereType<Map>()
        .map((m) => SmsEntry.fromMap(Map<String, dynamic>.from(m)))
        .toList();
    return list;
  }
}

class SmsEntry {
  final int? id;
  final String? address;
  final String? body;
  final DateTime? date;

  SmsEntry({this.id, this.address, this.body, this.date});

  factory SmsEntry.fromMap(Map<String, dynamic> map) => SmsEntry(
    id: (map['id'] is int)
        ? map['id'] as int
        : (map['id'] is num)
        ? (map['id'] as num).toInt()
        : null,
    address: map['address'] as String?,
    body: map['body'] as String?,
    date: (map['date'] is int)
        ? DateTime.fromMillisecondsSinceEpoch(map['date'] as int)
        : null,
  );
}
