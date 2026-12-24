import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_wheel.dart';

/// Lembar jam pengingat Dune: roda jam dua kolom (W06) dan tombol Simpan.
/// Hasilnya menit sejak tengah malam, atau null bila ditutup. Fungsinya sama
/// dengan pemilih jam di tampilan klasik.
Future<int?> showDuneReminderTime(BuildContext context, int initialMinutes) =>
    showDuneSheet<int>(
      context,
      title: 'Jam pengingat'.tr,
      builder: (context) => _ReminderWheelBody(initial: initialMinutes),
    );

class _ReminderWheelBody extends StatefulWidget {
  const _ReminderWheelBody({required this.initial});

  final int initial;

  @override
  State<_ReminderWheelBody> createState() => _ReminderWheelBodyState();
}

class _ReminderWheelBodyState extends State<_ReminderWheelBody> {
  late int _hour = (widget.initial ~/ 60).clamp(0, 23);
  late int _minute = widget.initial % 60;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      DuneTimeWheel(
        hour: _hour,
        minute: _minute,
        hourLabel: 'Jam'.tr,
        minuteLabel: 'Menit'.tr,
        onChanged: (h, m) => setState(() {
          _hour = h;
          _minute = m;
        }),
      ),
      const SizedBox(height: 16),
      DuneButton(
        label: 'Simpan'.tr,
        onPressed: () => Navigator.of(context).pop(_hour * 60 + _minute),
      ),
    ],
  );
}
