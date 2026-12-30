import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  runApp(const ProviderScope(child: ZelomuroApp()));
}

void _registerFontLicenses() {
  const fontLicenses = [
    ('Metrophobic', 'assets/fonts/Metrophobic/OFL.txt'),
    ('Geist', 'assets/fonts/Geist/OFL.txt'),
    ('Geist Mono', 'assets/fonts/GeistMono/OFL.txt'),
  ];

  LicenseRegistry.addLicense(() async* {
    for (final (family, path) in fontLicenses) {
      final licenseText = await rootBundle.loadString(path);
      yield LicenseEntryWithLineBreaks([family], licenseText);
    }
  });
}
