import 'package:flutter/material.dart';

import '../../services/appearance_service.dart';
import 'dune_theme.dart';

/// Di tema Dune seluruh rute memakai tema Dune, termasuk `context` milik State
/// halaman yang berada di atas `DuneScope`. Tanpa ini lembar, dialog, dan
/// kabar yang dibuka dari context tersebut tampil bergaya Tally klasik.
///
/// Di klasik tema di atasnya diteruskan apa adanya. Bentuk pohonnya sama di
/// kedua tampilan, jadi mengganti tema tidak membuang keadaan halaman.
class DuneRouteTheme extends StatelessWidget {
  const DuneRouteTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => Theme(
      data: switch (appearance) {
        Appearance.classic => Theme.of(context),
        Appearance.duneNight => DuneTheme.night,
        Appearance.duneDay => DuneTheme.day,
      },
      child: child,
    ),
  );
}
