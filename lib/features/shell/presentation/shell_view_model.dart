import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ShellTab { dashboard, apps, firewall, activity, settings }

class ShellViewModel extends Notifier<ShellTab> {
  @override
  ShellTab build() => ShellTab.dashboard;

  void selectTab(ShellTab tab) {
    state = tab;
  }
}

final shellViewModelProvider = NotifierProvider<ShellViewModel, ShellTab>(
  ShellViewModel.new,
);
