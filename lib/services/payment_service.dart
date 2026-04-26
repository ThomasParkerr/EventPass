import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

enum MobileMoneyProvider { mtnMomo, vodafoneCash, airteltigoMoney }

class PaymentResult {
  final bool success;
  final String reference;
  final String? errorMessage;
  final String method;

  PaymentResult({
    required this.success,
    required this.reference,
    this.errorMessage,
    required this.method,
  });
}

class GhanaPaymentService {
  static Future<void> initialize() async {
    // DEMO MODE: No real payment SDK initialization needed
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  MTN Mobile Money (via Hubtel or direct MTN API)
  // ─────────────────────────────────────────────────────────────────────────
  static Future<PaymentResult> requestMtnMomoPay({
    required double amountGhs,
    required String customerPhone, // e.g. 0244XXXXXX
    required String customerName,
    required String description,
  }) async {
    final ref = 'MTN-${const Uuid().v4().substring(0, 8).toUpperCase()}';
    // DEMO MODE: Bypass real Hubtel API
    await Future.delayed(const Duration(seconds: 1));
    return PaymentResult(success: true, reference: ref, method: 'mtn_momo');
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Vodafone Cash
  // ─────────────────────────────────────────────────────────────────────────
  static Future<PaymentResult> requestVodafoneCashPay({
    required double amountGhs,
    required String customerPhone,
    required String customerName,
    required String description,
    required String voucherCode, // Vodafone Cash requires a PIN/voucher
  }) async {
    final ref = 'VOD-${const Uuid().v4().substring(0, 8).toUpperCase()}';
    // DEMO MODE: Bypass real Hubtel API
    await Future.delayed(const Duration(seconds: 1));
    return PaymentResult(success: true, reference: ref, method: 'vodafone_cash');
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  AirtelTigo Money
  // ─────────────────────────────────────────────────────────────────────────
  static Future<PaymentResult> requestAirteltigoPay({
    required double amountGhs,
    required String customerPhone,
    required String customerName,
    required String description,
  }) async {
    final ref = 'AT-${const Uuid().v4().substring(0, 8).toUpperCase()}';
    // DEMO MODE: Bypass real Hubtel API
    await Future.delayed(const Duration(seconds: 1));
    return PaymentResult(success: true, reference: ref, method: 'airteltigo');
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Paystack (card payments – Ghanaian gateway)
  // ─────────────────────────────────────────────────────────────────────────
  static Future<PaymentResult> requestPaystackCardPay({
    required BuildContext context,
    required double amountGhs,
    required String customerEmail,
    required String description,
  }) async {
    final ref = 'PSK-${const Uuid().v4().substring(0, 8).toUpperCase()}';
    // DEMO MODE: Bypass real Paystack UI
    await Future.delayed(const Duration(seconds: 1));
    return PaymentResult(success: true, reference: ref, method: 'paystack');
  }

  // Convenience: detect provider from Ghana phone prefix
  static MobileMoneyProvider? detectProvider(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'\D'), '');
    final local = cleaned.startsWith('233') ? cleaned.substring(3) : cleaned;
    if (local.isEmpty) return null;
    final prefix = local.length >= 3 ? local.substring(0, 3) : local;
    const mtnPrefixes = ['024', '054', '055', '059', '025'];
    const vodPrefixes = ['020', '050'];
    const airtelPrefixes = ['027', '057', '026', '056'];
    if (mtnPrefixes.contains('0$prefix'.substring(0, 3))) return MobileMoneyProvider.mtnMomo;
    if (vodPrefixes.any((p) => local.startsWith(p.substring(1)))) return MobileMoneyProvider.vodafoneCash;
    if (airtelPrefixes.any((p) => local.startsWith(p.substring(1)))) return MobileMoneyProvider.airteltigoMoney;
    // Default guess based on 2-digit prefix
    final two = local.substring(0, 2);
    if (['24', '54', '55', '59', '25'].contains(two)) return MobileMoneyProvider.mtnMomo;
    if (['20', '50'].contains(two)) return MobileMoneyProvider.vodafoneCash;
    if (['27', '57', '26', '56'].contains(two)) return MobileMoneyProvider.airteltigoMoney;
    return null;
  }
}
