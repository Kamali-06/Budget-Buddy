import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transaction_provider.dart';
import '../utils/export_utils.dart';
import '../utils/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  static const route = '/settings';
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  TimeOfDay _selectedTime = const TimeOfDay(hour: 21, minute: 0); // Default 9 PM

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
        final timeText = '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';
        
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Daily summary scheduled for $timeText',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final txns = context.watch<TransactionProvider>().transactions;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const ListTile(title: Text('Theme')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('System'),
                  icon: Icon(Icons.brightness_auto),
                ),
              ],
              selected: {theme.themeMode},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  theme.setTheme(selection.first);
                }
              },
            ),
          ),
          const Divider(),
          ListTile(
            title: const Text('Export CSV'),
            onTap: () async {
              final file = await ExportUtils.exportCsv(txns);
              await ExportUtils.shareFile(file);
            },
          ),
          ListTile(
            title: const Text('Export PDF'),
            onTap: () async {
              final file = await ExportUtils.exportPdf(txns);
              await ExportUtils.shareFile(file);
            },
          ),
          const Divider(),
          const ListTile(
            title: Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ListTile(
            title: const Text('Daily Expense Summary'),
            subtitle: Text('Current time: ${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}'),
            trailing: const Icon(Icons.schedule),
            onTap: () => _showTimePickerDialog(context),
          ),
          ListTile(
            title: const Text('Schedule Weekly Summary (Sun 9:00 PM)'),
            onTap: () => NotificationService.instance.scheduleWeeklyAt(
              weekday: DateTime.sunday,
              time: const TimeOfDay(hour: 21, minute: 0),
            ),
          ),
          ListTile(
            title: const Text('Schedule Monthly Summary (1st 9:00 PM)'),
            onTap: () => NotificationService.instance.scheduleMonthlyAt(
              day: 1,
              time: const TimeOfDay(hour: 21, minute: 0),
            ),
          ),
        ],
      ),
    );
  }
}
