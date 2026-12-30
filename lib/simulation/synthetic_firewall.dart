import 'simulated.dart';

class SimulatedFirewallRule {
  const SimulatedFirewallRule({
    required this.appName,
    required this.packageName,
    required this.wifiAllowed,
    required this.mobileAllowed,
  });

  final String appName;
  final String packageName;
  final bool wifiAllowed;
  final bool mobileAllowed;
}

const Simulated<List<SimulatedFirewallRule>> kSimulatedFirewallRules =
    Simulated([
      SimulatedFirewallRule(
        appName: 'Luminary Social (example)',
        packageName: 'example.luminary.social',
        wifiAllowed: true,
        mobileAllowed: false,
      ),
      SimulatedFirewallRule(
        appName: 'QuickCart (example)',
        packageName: 'example.quickcart.shop',
        wifiAllowed: true,
        mobileAllowed: true,
      ),
      SimulatedFirewallRule(
        appName: 'DocuScan (example)',
        packageName: 'example.docuscan.pdf',
        wifiAllowed: false,
        mobileAllowed: false,
      ),
      SimulatedFirewallRule(
        appName: 'VeloMap (example)',
        packageName: 'example.velomap.nav',
        wifiAllowed: true,
        mobileAllowed: true,
      ),
    ]);
