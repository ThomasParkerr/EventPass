import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_paystack/flutter_paystack.dart';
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
  static final Dio _dio = Dio();
  static const String _hubtelBaseUrl = 'https://api.hubtel.com/v1';
  // Paystack plugin for card payments
  static final _paystackPlugin = PaystackPlugin();
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    final key = dotenv.env['PAYSTACK_PUBLIC_KEY'] ?? '';
    if (key.isNotEmpty) {
      await _paystackPlugin.initialize(publicKey: key);
    }
    _initialized = true;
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
    try {
      final clientId = dotenv.env['HUBTEL_CLIENT_ID'] ?? '';
      final clientSecret = dotenv.env['HUBTEL_CLIENT_SECRET'] ?? '';
      final salesId = dotenv.env['HUBTEL_SALES_ID'] ?? '';

      if (clientId.isEmpty) {
        // Sandbox / demo mode
        await Future.delayed(const Duration(seconds: 2));
        return PaymentResult(success: true, reference: ref, method: 'mtn_momo');
      }

      final response = await _dio.post(
        '$_hubtelBaseUrl/merchantaccount/merchants/$salesId/receive/mobilemoney',
        options: Options(
          headers: {
            'Authorization':
                'Basic ${base64Encode(utf8.encode('$clientId:$clientSecret'))}',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'CustomerName': customerName,
          'CustomerMsisdn': customerPhone,
          'CustomerEmail': '',
          'Channel': 'mtn-gh',
          'Amount': amountGhs,
          'PrimaryCallbackUrl': dotenv.env['PAYMENT_CALLBACK_URL'] ?? '',
          'Description': description,
          'ClientReference': ref,
        },
      );

      if (response.statusCode == 200) {
        return PaymentResult(success: true, reference: ref, method: 'mtn_momo');
      }
      return PaymentResult(
        success: false,
        reference: ref,
        method: 'mtn_momo',
        errorMessage: 'MoMo payment failed. Please try again.',
      );
    } catch (e) {
      debugPrint('MTN MoMo Error: $e');
      return PaymentResult(
        success: false,
        reference: ref,
        method: 'mtn_momo',
        errorMessage: 'Unable to process MoMo payment.',
      );
    }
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
    try {
      final clientId = dotenv.env['HUBTEL_CLIENT_ID'] ?? '';
      if (clientId.isEmpty) {
        await Future.delayed(const Duration(seconds: 2));
        return PaymentResult(success: true, reference: ref, method: 'vodafone_cash');
      }

      final clientSecret = dotenv.env['HUBTEL_CLIENT_SECRET'] ?? '';
      final salesId = dotenv.env['HUBTEL_SALES_ID'] ?? '';

      final response = await _dio.post(
        '$_hubtelBaseUrl/merchantaccount/merchants/$salesId/receive/mobilemoney',
        options: Options(
          headers: {
            'Authorization':
                'Basic ${base64Encode(utf8.encode('$clientId:$clientSecret'))}',
          },
        ),
        data: {
          'CustomerName': customerName,
          'CustomerMsisdn': customerPhone,
          'Channel': 'vodafone-gh',
          'Amount': amountGhs,
          'VoucherCode': voucherCode,
          'PrimaryCallbackUrl': dotenv.env['PAYMENT_CALLBACK_URL'] ?? '',
          'Description': description,
          'ClientReference': ref,
        },
      );

      if (response.statusCode == 200) {
        return PaymentResult(success: true, reference: ref, method: 'vodafone_cash');
      }
      return PaymentResult(
        success: false,
        reference: ref,
        method: 'vodafone_cash',
        errorMessage: 'Vodafone Cash payment failed.',
      );
    } catch (e) {
      return PaymentResult(
        success: false,
        reference: ref,
        method: 'vodafone_cash',
        errorMessage: 'Unable to process Vodafone Cash payment.',
      );
    }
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
    try {
      final clientId = dotenv.env['HUBTEL_CLIENT_ID'] ?? '';
      if (clientId.isEmpty) {
        await Future.delayed(const Duration(seconds: 2));
        return PaymentResult(success: true, reference: ref, method: 'airteltigo');
      }

      final clientSecret = dotenv.env['HUBTEL_CLIENT_SECRET'] ?? '';
      final salesId = dotenv.env['HUBTEL_SALES_ID'] ?? '';

      final response = await _dio.post(
        '$_hubtelBaseUrl/merchantaccount/merchants/$salesId/receive/mobilemoney',
        options: Options(
          headers: {
            'Authorization':
                'Basic ${base64Encode(utf8.encode('$clientId:$clientSecret'))}',
          },
        ),
        data: {
          'CustomerName': customerName,
          'CustomerMsisdn': customerPhone,
          'Channel': 'airteltigo-gh',
          'Amount': amountGhs,
          'PrimaryCallbackUrl': dotenv.env['PAYMENT_CALLBACK_URL'] ?? '',
          'Description': description,
          'ClientReference': ref,
        },
      );

      if (response.statusCode == 200) {
        return PaymentResult(success: true, reference: ref, method: 'airteltigo');
      }
      return PaymentResult(
        success: false,
        reference: ref,
        method: 'airteltigo',
        errorMessage: 'AirtelTigo payment failed.',
      );
    } catch (e) {
      return PaymentResult(
        success: false,
        reference: ref,
        method: 'airteltigo',
        errorMessage: 'Unable to process AirtelTigo payment.',
      );
    }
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
    await initialize();
    if (!context.mounted) {
      return PaymentResult(success: false, reference: '', method: 'paystack', errorMessage: 'Session expired');
    }
    final ref = 'PSK-${const Uuid().v4().substring(0, 8).toUpperCase()}';
    final charge = Charge()
      ..amount = (amountGhs * 100).toInt() // Paystack uses pesewas
      ..email = customerEmail
      ..reference = ref
      ..currency = 'GHS'
      ..putMetaData('description', description);

    try {
      final response = await _paystackPlugin.checkout(
        context,
        method: CheckoutMethod.card,
        charge: charge,
      );

      if (response.status) {
        return PaymentResult(
          success: true,
          reference: response.reference ?? ref,
          method: 'paystack',
        );
      }
      return PaymentResult(
        success: false,
        reference: ref,
        method: 'paystack',
        errorMessage: response.message,
      );
    } catch (e) {
      return PaymentResult(
        success: false,
        reference: ref,
        method: 'paystack',
        errorMessage: 'Card payment error.',
      );
    }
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
