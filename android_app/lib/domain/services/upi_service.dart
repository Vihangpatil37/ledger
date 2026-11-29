import '../../core/money.dart';

class UpiService {
  static final RegExp _vpaRegex = RegExp(r'^[\w.-]+@[\w.-]+$');

  /// Builds a standard NPCI compliant UPI Payment URI string.
  ///
  /// Format: `upi://pay?pa=VPA&pn=Name&am=Amount&cu=INR&tn=Note`
  /// Returns null if [pa] is an invalid UPI ID format.
  static String? buildUpiUri({
    required String pa,
    required String pn,
    int? amountPaise,
    String? tn,
    String cu = 'INR',
  }) {
    final cleanPa = pa.trim();
    if (!_vpaRegex.hasMatch(cleanPa)) {
      return null;
    }

    final cleanPn = pn.trim().isEmpty ? 'Chai Ledger' : pn.trim();
    final queryParams = <String, String>{
      'pa': cleanPa,
      'pn': cleanPn,
      'cu': cu,
    };

    if (amountPaise != null && amountPaise > 0) {
      queryParams['am'] = Money.formatPaise(amountPaise);
    }

    if (tn != null && tn.trim().isNotEmpty) {
      final cleanTn = tn.trim();
      queryParams['tn'] = cleanTn.length > 50 ? cleanTn.substring(0, 50) : cleanTn;
    }

    final pairs = <String>[];
    for (final entry in queryParams.entries) {
      pairs.add('${entry.key}=${Uri.encodeComponent(entry.value)}');
    }

    return 'upi://pay?${pairs.join('&')}';
  }

  /// Returns parsed [Uri] object for `url_launcher`.
  static Uri? buildUpiUriObject({
    required String pa,
    required String pn,
    int? amountPaise,
    String? tn,
    String cu = 'INR',
  }) {
    final str = buildUpiUri(
      pa: pa,
      pn: pn,
      amountPaise: amountPaise,
      tn: tn,
      cu: cu,
    );
    return str != null ? Uri.tryParse(str) : null;
  }
}
