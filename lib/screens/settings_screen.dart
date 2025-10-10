// ignore_for_file: deprecated_member_use, use_build_context_synchronously, duplicate_ignore

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transaction_provider.dart';
import '../utils/notification_service.dart';
import '../widgets/export_dialog.dart';

class SettingsScreen extends StatefulWidget {
  static const route = '/settings';
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  TimeOfDay _selectedTime = const TimeOfDay(
    hour: 21,
    minute: 0,
  ); // Default 9 PM

  @override
  void initState() {
    super.initState();
    _loadSavedDailyTime();
  }

  Future<void> _loadSavedDailyTime() async {
    final saved = await NotificationService.instance.getSavedDailyTime();
    if (!mounted) return;
    if (saved != null) {
      setState(() => _selectedTime = saved);
    }
  }

  Future<void> _showTimePickerDialog(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      helpText: 'Select notification time',
    );

    if (picked != null && mounted) {
      // Capture messenger before async operations
      // ignore: use_build_context_synchronously
      final messenger = ScaffoldMessenger.of(context);

      setState(() {
        _selectedTime = picked;
      });

      // Schedule the notification at selected time
      await NotificationService.instance.scheduleDailyAt(_selectedTime);

      // Show confirmation
      if (mounted) {
        final timeText =
            '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

        messenger.showSnackBar(
          SnackBar(content: Text('Daily summary scheduled for $timeText')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final txns = context.watch<TransactionProvider>().transactions;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.arrow_back, size: 20),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF8360c3), const Color(0xFF2ebf91)]
                        : [const Color(0xFF667eea), const Color(0xFF764ba2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.settings_outlined,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'App Settings',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Customize your Budget Buddy experience',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Theme Settings Card
              _buildSettingsCard(
                context: context,
                title: 'Appearance',
                icon: Icons.palette_outlined,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.brightness_6_outlined,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Theme Mode',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: const Text('Light'),
                          icon: Icon(
                            Icons.light_mode,
                            color: theme.themeMode == ThemeMode.light
                                ? Colors.white
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: const Text('Dark'),
                          icon: Icon(
                            Icons.dark_mode,
                            color: theme.themeMode == ThemeMode.dark
                                ? Colors.white
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: const Text('System'),
                          icon: Icon(
                            Icons.brightness_auto,
                            color: theme.themeMode == ThemeMode.system
                                ? Colors.white
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                      selected: {theme.themeMode},
                      onSelectionChanged: (selection) {
                        if (selection.isNotEmpty) {
                          theme.setTheme(selection.first);
                        }
                      },
                      style: ButtonStyle(
                        backgroundColor:
                            MaterialStateProperty.resolveWith<Color?>((states) {
                              if (states.contains(MaterialState.selected)) {
                                return Theme.of(context).colorScheme.primary;
                              }
                              return null;
                            }),
                        foregroundColor:
                            MaterialStateProperty.resolveWith<Color?>((states) {
                              if (states.contains(MaterialState.selected)) {
                                return Colors.white;
                              }
                              return Theme.of(context).colorScheme.primary;
                            }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Export Settings Card
              _buildSettingsCard(
                context: context,
                title: 'Data Export',
                icon: Icons.download_outlined,
                child: Column(
                  children: [
                    _buildSettingsItem(
                      context: context,
                      icon: Icons.file_download_outlined,
                      title: 'Export Transactions',
                      subtitle: 'Export with date range selection (CSV/PDF)',
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) =>
                              ExportDialog(transactions: txns),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Notifications Settings Card
              _buildSettingsCard(
                context: context,
                title: 'Notifications',
                icon: Icons.notifications_outlined,
                child: Column(
                  children: [
                    _buildSettingsItem(
                      context: context,
                      icon: Icons.schedule_outlined,
                      title: 'Daily Expense Summary',
                      subtitle:
                          'Daily spending report at ${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')} - Today\'s expenses & budget status 📊',
                      onTap: () => _showTimePickerDialog(context),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildSettingsItem(
                      context: context,
                      icon: Icons.calendar_view_week_outlined,
                      title: 'Weekly Expense Summary',
                      subtitle:
                          'Every Sunday at 9:00 PM - 7 days spending analysis & weekly comparison 📈',
                      onTap: () async {
                        await NotificationService.instance.scheduleWeeklyAt(
                          weekday: DateTime.sunday,
                          time: const TimeOfDay(hour: 21, minute: 0),
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Weekly summary scheduled for every Sunday at 9:00 PM',
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildSettingsItem(
                      context: context,
                      icon: Icons.calendar_month_outlined,
                      title: 'Monthly Expense Summary',
                      subtitle:
                          '1st of month at 9:00 PM - Complete monthly overview & category breakdown 📅',
                      onTap: () async {
                        await NotificationService.instance.scheduleMonthlyAt(
                          day: 1,
                          time: const TimeOfDay(hour: 21, minute: 0),
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Monthly summary scheduled for 1st of every month at 9:00 PM',
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildSettingsItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              trailing,
            ] else
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
              ),
          ],
        ),
      ),
    );
  }
}
