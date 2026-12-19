import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/medicine.dart';
import '../services/app_state.dart';
import '../widgets/detail_sheet.dart';
import '../widgets/medicine_card.dart';
import 'edit_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Counts depend on today's date, so refresh when the app comes back.
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      widget.state.syncAlerts();
    }
  }

  void _add() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => EditScreen(state: widget.state),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final s = S.of(context);
    final now = DateTime.now();
    final items = widget.state.sorted(now);
    final due = widget.state.needRefill(now);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('appTitle')),
        actions: [
          IconButton(
            tooltip: s.t('settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => SettingsScreen(state: widget.state),
            )),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(s.t('addMedicine')),
      ),
      body: items.isEmpty
          ? _Empty(s: s)
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: due > 0
                        ? scheme.errorContainer
                        : scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        due > 0
                            ? Icons.shopping_bag_outlined
                            : Icons.check_circle_outline,
                        color: due > 0
                            ? scheme.onErrorContainer
                            : scheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          due > 0
                              ? s.t('needRefill', {'n': '$due'})
                              : s.t('allGood'),
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: due > 0
                                    ? scheme.onErrorContainer
                                    : scheme.onSecondaryContainer,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final Medicine m in items)
                  MedicineCard(
                    key: ValueKey(m.id),
                    medicine: m,
                    now: now,
                    onTap: () => showDetailSheet(context, widget.state, m.id),
                  ),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.s});

  final S s;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.medication_outlined,
                size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(s.t('emptyTitle'), style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              s.t('emptyBody'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
