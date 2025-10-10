// ignore_for_file: unnecessary_brace_in_string_interps

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'platform_sms.dart';

import '../models/transaction_model.dart';
import 'transaction_repository.dart';
import '../utils/notification_service.dart';

/// Listens to incoming SMS and auto-creates expense transactions
class SMSExpenseService {
  SMSExpenseService({required TransactionRepository repository})
    : _repository = repository;

  final TransactionRepository _repository;

  // Note: We no longer need random UUIDs for SMS-derived transactions

  bool _started = false;
  Timer? _timer;
  Timer? _permTimer;
  static const _prefsKeyLastEpoch = 'sms_auto_last_epoch_ms';
  static const _prefsKeySeenIds = 'sms_auto_seen_ids';
  int _lastProcessedEpochMs = 0;
  // Tracks processed Android SMS _id values so each message is processed once
  final Set<String> _seen = <String>{};

  Future<void> start() async {
    if (_started) return;
    _started = true;

    var granted = await PlatformSms.ensurePermission();
    if (!granted) {
      if (kDebugMode) {
        debugPrint('[SMSExpenseService] SMS permission not granted.');
      }
      // Keep checking every 5s; when granted, start polling
      _permTimer?.cancel();
      _permTimer = Timer.periodic(const Duration(seconds: 5), (t) async {
        granted = await PlatformSms.ensurePermission();
        if (granted) {
          t.cancel();
          _beginPolling();
        }
      });
      return;
    }

    _beginPolling();
  }

  void _beginPolling() async {
    // Load last processed epoch from preferences
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastProcessedEpochMs = prefs.getInt(_prefsKeyLastEpoch) ?? 0;
      final ids = prefs.getStringList(_prefsKeySeenIds) ?? const [];
      _seen
        ..clear()
        ..addAll(ids);
    } catch (_) {}

    // Start periodic polling (every 30 seconds) to parse latest SMS
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) async {
      try {
        final since = DateTime.fromMillisecondsSinceEpoch(
          _lastProcessedEpochMs > 0
              ? _lastProcessedEpochMs
              : DateTime.now().millisecondsSinceEpoch - 5 * 60 * 1000,
        );
        final messages = await PlatformSms.recentSms(count: 30);
        // Process in chronological order
        final ordered = messages
          ..sort(
            (a, b) => (a.date ?? DateTime(0)).compareTo(b.date ?? DateTime(0)),
          );
        for (final msg in ordered) {
          final date = msg.date ?? DateTime.now();
          if (date.isBefore(since)) continue;
          final body = msg.body ?? '';
          if (body.isEmpty) continue;
          final parsed = _parseMessage(body);
          if (parsed == null) continue;

          // Determine credit(+ income) vs debit(- expense)
          final upper = body.toUpperCase();
          final isCredit = RegExp(
            r'\b(CREDIT|CREDITED|REFUND|NEFT\s*CR|IMPS\s*CR|UPI\s*CREDIT|CR\b)\b',
          ).hasMatch(upper);
          final signedAmount = isCredit ? parsed.amount : -parsed.amount;
          final category = isCredit ? 'Income' : parsed.category;

          // Build a deterministic transaction id from SMS id for DB-level de-dupe
          final smsIdStr = (msg.id?.toString().isNotEmpty == true)
              ? msg.id!.toString()
              : '${date.millisecondsSinceEpoch}:${body.hashCode}';
          final txnId = 'sms:$smsIdStr';

          // Skip if this SMS id was already processed
          if (_seen.contains(smsIdStr)) continue;

          final txn = TransactionModel(
            id: txnId,
            title: parsed.merchant,
            amount: signedAmount,
            category: category,
            date: date,
            note: 'Auto from SMS (${msg.address ?? 'BANK'})',
          );
          await _repository.add(
            txn,
          ); // deterministic id -> overwrite if re-seen, no duplicates
          await NotificationService.instance.showNow(
            title: isCredit ? 'Income recorded' : 'Expense recorded',
            body:
                '${category}: ₹${signedAmount.abs().toStringAsFixed(2)} @ ${parsed.merchant}',
          );

          // Update last processed timestamp
          final epoch = date.millisecondsSinceEpoch;
          if (epoch > _lastProcessedEpochMs) {
            _lastProcessedEpochMs = epoch;
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setInt(_prefsKeyLastEpoch, _lastProcessedEpochMs);
            } catch (_) {}
          }

          // Persist seen SMS ids (bounded)
          _seen.add(smsIdStr);
          try {
            if (_seen.length > 200) {
              // Keep it from growing without bound
              _seen.remove(_seen.first);
            }
            final prefs = await SharedPreferences.getInstance();
            await prefs.setStringList(_prefsKeySeenIds, _seen.toList());
          } catch (_) {}
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[SMSExpenseService] Poll error: $e');
        }
      }
    });
  }

  void dispose() {
    _timer?.cancel();
  }

  _Parsed? _parseMessage(String message) {
    final text = message.toUpperCase();

    // Heuristics: detect debit/UPI/spend messages only
    final isDebit = RegExp(
      r'\b(DEBIT|DEBITED|SPENT|PURCHASE|PURCHASED|WITHDRAWN|TXN|TRANSACTION)\b',
    ).hasMatch(text);
    final isUpi = RegExp(r'\bUPI\b').hasMatch(text);
    final isCard = RegExp(r'\bCARD\b').hasMatch(text);
    final isCredit = RegExp(
      r'\b(CREDIT|CREDITED|REFUND|NEFT\s*CR|IMPS\s*CR|UPI\s*CREDIT|CR\b)\b',
    ).hasMatch(text);
    // Require a debit-like indicator if UPI or CARD appears
    if (!(isDebit || isUpi || isCard || isCredit)) return null;

    // Amount: Rs.123.45 / INR 123.45 / 123.45
    final amountMatch = RegExp(
      r'(?:RS\.?|INR|AMT|AMOUNT)\s*[:]?\s*([0-9]{1,3}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?|[0-9]+(?:\.[0-9]{1,2})?)',
    ).firstMatch(text);
    if (amountMatch == null) return null;
    final amtStr = amountMatch.group(1)!.replaceAll(',', '');
    final amount = double.tryParse(amtStr);
    if (amount == null || amount <= 0) return null;

    // Merchant: after "AT" or "TO" or "FROM/FRM" or UPI patterns
    String merchant = 'Merchant';
    final m1 = RegExp(
      r'\b(?:AT|TO|FROM|FRM)\s+([A-Z0-9 &\-_.]{2,30})',
    ).firstMatch(text);
    if (m1 != null) {
      merchant = m1.group(1)!.trim();
    } else {
      // fallback: use tokens after UPI to
      final m2 = RegExp(
        r'\bUPI.*?\bTO\s+([A-Z0-9@._\-]{2,30})',
      ).firstMatch(text);
      if (m2 != null) {
        merchant = m2.group(1)!.trim();
      } else {
        final m3 = RegExp(
          r'\bUPI.*?\bFROM\s+([A-Z0-9@._\-]{2,30})',
        ).firstMatch(text);
        if (m3 != null) merchant = m3.group(1)!.trim();
      }
    }
    merchant = merchant.replaceAll(RegExp(r'\s+\d+.*'), '').trim();
    merchant = merchant.replaceAll(RegExp(r'[^A-Z0-9 .\-]'), '').trim();
    if (merchant.isEmpty) merchant = 'Unknown';

    final category = _categorize(merchant.toUpperCase());
    return _Parsed(amount: amount, merchant: merchant, category: category);
  }

  String _categorize(String merchantUpper) {
    const keywords = <String, String>{
      // Food
      'SWIGGY': 'Food',
      'ZOMATO': 'Food',
      'KFC': 'Food',
      'DOMINOS': 'Food',
      'MCDONALD': 'Food',
      // Groceries
      'DMART': 'Groceries',
      'BIGBASKET': 'Groceries',
      'RELIANCE': 'Groceries',
      'MORE': 'Groceries',
      // Shopping
      'AMAZON': 'Shopping',
      'FLIPKART': 'Shopping',
      'AJIO': 'Shopping',
      'MYNTRA': 'Shopping',
      // Transport
      'OLA': 'Transport',
      'UBER': 'Transport',
      'RAPIDO': 'Transport',
      'BPCL': 'Transport',
      'HPCL': 'Transport',
      'INDIAN OIL': 'Transport',
      // Entertainment
      'BOOKMYSHOW': 'Entertainment',
      'NETFLIX': 'Entertainment',
      'SPOTIFY': 'Entertainment',
      'PRIME': 'Entertainment',
    };

    for (final entry in keywords.entries) {
      if (merchantUpper.contains(entry.key)) return entry.value;
    }
    return 'Others';
  }
}

class _Parsed {
  _Parsed({
    required this.amount,
    required this.merchant,
    required this.category,
  });
  final double amount;
  final String merchant;
  final String category;
}
