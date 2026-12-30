import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/workspace.dart';
import '../../providers/device_providers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/staggered_entrance.dart';

/// Devices screen: review signed-in devices, toggle active state and remove
/// devices that are no longer used.
class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  final Set<int> _busy = <int>{};

  Future<void> _refresh() {
    return ref.read(devicesControllerProvider.notifier).refresh();
  }

  Future<void> _toggle(DeviceRecord device, bool isActive) async {
    setState(() => _busy.add(device.deviceId));
    try {
      await ref
          .read(devicesControllerProvider.notifier)
          .setActive(device, isActive);
      if (!mounted) return;
      showAppSnackBar(
        context,
        isActive
            ? '${device.deviceName} turned on'
            : '${device.deviceName} turned off',
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not update this device.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy.remove(device.deviceId));
    }
  }

  Future<void> _remove(DeviceRecord device) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove device?',
      message:
          'Remove "${device.deviceName}" from your devices? This cannot be undone.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy.add(device.deviceId));
    try {
      await ref.read(devicesControllerProvider.notifier).delete(device);
      if (!mounted) return;
      showAppSnackBar(context, 'Device removed');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not remove this device.', isError: true);
    } finally {
      if (mounted) setState(() => _busy.remove(device.deviceId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final devicesState = ref.watch(devicesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Devices')),
      body: AsyncValueView<List<DeviceRecord>>(
        value: devicesState,
        onRetry: _refresh,
        builder: (devices) {
          final sorted = [...devices]
            ..sort((a, b) {
              if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
              return a.deviceName.toLowerCase().compareTo(
                b.deviceName.toLowerCase(),
              );
            });
          final activeCount = devices.where((device) => device.isActive).length;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                28 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                AppCard(
                  borderRadius: BorderRadius.circular(22),
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      AppIcons.shield(size: 18, color: scheme.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          devices.isEmpty
                              ? 'Devices that sign in to your account will appear here.'
                              : '$activeCount of ${devices.length} ${devices.length == 1 ? 'device' : 'devices'} active. Turn a device off to mark it inactive.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const SectionHeader(title: 'Signed-in devices'),
                const SizedBox(height: 10),
                if (sorted.isEmpty)
                  EmptyState(
                    icon: AppIcons.shield(size: 22, color: scheme.accent),
                    title: 'No devices yet',
                    message:
                        'When you sign in on a phone or computer, it shows up here.',
                  )
                else
                  for (var i = 0; i < sorted.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StaggeredEntrance(
                        index: i,
                        child: _DeviceCard(
                          device: sorted[i],
                          busy: _busy.contains(sorted[i].deviceId),
                          onToggle: (value) => _toggle(sorted[i], value),
                          onRemove: () => _remove(sorted[i]),
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.busy,
    required this.onToggle,
    required this.onRemove,
  });

  final DeviceRecord device;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lastSeen = device.lastSeenAt == null
        ? 'Never seen'
        : 'Last seen ${Formatters.dateTime(device.lastSeenAt!)}';

    return AppCard(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          CategoryBadge(
            iconData: _platformIcon(device.platform),
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.deviceName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${_platformLabel(device.platform)} · $lastSeen',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Switch(
            value: device.isActive,
            onChanged: busy ? null : onToggle,
          ),
          PopupMenuButton<String>(
            tooltip: 'Device actions',
            enabled: !busy,
            icon: Icon(
              Icons.more_horiz_rounded,
              color: scheme.onSurfaceVariant,
            ),
            onSelected: (value) {
              if (value == 'remove') onRemove();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'remove', child: Text('Remove device')),
            ],
          ),
        ],
      ),
    );
  }

  static IconData _platformIcon(String platform) {
    switch (platform.toLowerCase()) {
      case 'android':
        return Icons.android_rounded;
      case 'ios':
        return Icons.phone_iphone_rounded;
      case 'macos':
        return Icons.laptop_mac_rounded;
      case 'windows':
        return Icons.desktop_windows_rounded;
      case 'linux':
        return Icons.terminal_rounded;
      case 'web':
        return Icons.language_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  static String _platformLabel(String platform) {
    final text = platform.trim();
    if (text.isEmpty) return 'Unknown platform';
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }
}
