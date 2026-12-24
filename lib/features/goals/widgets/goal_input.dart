import 'package:flutter/services.dart';

import '../../../core/utils/formatter.dart';

/// Format ribuan saat mengetik nominal (1.500.000). Dipakai isian tabungan di
/// kedua tema.
class GoalThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = formatIdrPlain(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Angka rupiah dari isian bertitik ribuan; 0 bila kosong.
int goalDigits(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// Pemeriksaan isian tujuan, sama di semua tema. Mengembalikan kunci pesan
/// (diterjemahkan pemanggil) atau null bila isiannya sah.
abstract final class GoalFormRules {
  static const nameRequired = 'Nama tujuan wajib diisi.';
  static const targetPositive = 'Target harus lebih dari nol.';
  static const savedOverTarget = 'Yang terkumpul tidak boleh melebihi target.';

  static String? validate({
    required String name,
    required int target,
    required int saved,
  }) {
    if (name.trim().isEmpty) return nameRequired;
    if (target <= 0) return targetPositive;
    if (saved > target) return savedOverTarget;
    return null;
  }
}
