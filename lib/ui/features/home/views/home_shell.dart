import 'package:flutter/material.dart';

import '../../schedule/view_models/schedule_view_model.dart';
import '../../schedule/views/schedule_view.dart';
import '../../servers/view_models/servers_view_model.dart';
import '../../servers/views/server_form_sheet.dart';
import '../../servers/views/servers_view.dart';
import '../../settings/view_models/settings_view_model.dart';
import '../../settings/views/settings_view.dart';
import '../../stats/view_models/stats_view_model.dart';
import '../../stats/views/stats_view.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.scheduleViewModel,
    required this.serversViewModel,
    required this.statsViewModel,
    required this.settingsViewModel,
  });

  final ScheduleViewModel scheduleViewModel;
  final ServersViewModel serversViewModel;
  final StatsViewModel statsViewModel;
  final SettingsViewModel settingsViewModel;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      ScheduleView(
        viewModel: widget.scheduleViewModel,
        onGoToServers: () => setState(() => _selectedIndex = 1),
        onGoToStats: () => setState(() => _selectedIndex = 2),
        onCreateNewServer: () => ServerFormSheet.show(
          context,
          viewModel: widget.serversViewModel,
        ),
      ),
      ServersView(viewModel: widget.serversViewModel),
      StatsView(viewModel: widget.statsViewModel),
      SettingsView(viewModel: widget.settingsViewModel),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Cronograma',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Servidores',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Estadísticas',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune_rounded),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}
