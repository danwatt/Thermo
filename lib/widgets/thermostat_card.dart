import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/ha_entity.dart';
import '../services/ha_websocket_service.dart';
import '../services/settings_service.dart';

class ThermostatCard extends StatelessWidget {
  final HaEntity entity;

  const ThermostatCard({Key? key, required this.entity}) : super(key: key);

  void _adjustTemp(BuildContext context, double amount) {
    var haService = context.read<HaWebSocketService>();
    final newTemp = entity.targetTemperature + amount;
    haService.setTemperature(entity.entityId, newTemp);
  }

  void _adjustTempLow(BuildContext context, double amount) {
    var haService = context.read<HaWebSocketService>();
    final newLow = entity.targetTempLow + amount;
    haService.setTemperatureRange(entity.entityId, newLow, entity.targetTempHigh);
  }

  void _adjustTempHigh(BuildContext context, double amount) {
    var haService = context.read<HaWebSocketService>();
    final newHigh = entity.targetTempHigh + amount;
    haService.setTemperatureRange(entity.entityId, entity.targetTempLow, newHigh);
  }

  void _setHvacMode(BuildContext context, String mode) {
    var haService = context.read<HaWebSocketService>();
    haService.setHvacMode(entity.entityId, mode);
  }

  void _setFanMode(BuildContext context, String mode) {
    var haService = context.read<HaWebSocketService>();
    haService.setFanMode(entity.entityId, mode);
  }

  void _showContextMenu(BuildContext context, Offset position) {
    final settings = context.read<SettingsService>();
    final isHidden = settings.isHidden(entity.entityId);

    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(position.dx, position.dy, position.dx, position.dy),
      items: [
        PopupMenuItem(
          value: 'toggle_hide',
          child: Text(isHidden ? 'Unhide Thermostat' : 'Hide Thermostat'),
        ),
      ],
    ).then((value) {
      if (value == 'toggle_hide') {
        settings.toggleHidden(entity.entityId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isHidden = settings.isHidden(entity.entityId);

    return GestureDetector(
      onSecondaryTapDown: (details) => _showContextMenu(context, details.globalPosition),
      onLongPressStart: (details) => _showContextMenu(context, details.globalPosition),
      child: Opacity(
        opacity: isHidden ? 0.5 : 1.0,
        child: Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  entity.friendlyName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Icon(
                  _getHvacIcon(entity.hvacMode),
                  color: _getHvacColor(entity.hvacMode),
                  size: 28,
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Current Temp
                Column(
                  children: [
                    const Text('Current', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text(
                      '${entity.currentTemperature.toStringAsFixed(1)}°',
                      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                
                if (entity.isDualSetpoint) ...[
                  // Heat To (Low)
                  Column(
                    children: [
                      const Text('Heat to', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => _adjustTempLow(context, -1),
                            color: Colors.orange,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${entity.targetTempLow.toStringAsFixed(1)}°',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => _adjustTempLow(context, 1),
                            color: Colors.orange,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ],
                  ),
                  // Cool To (High)
                  Column(
                    children: [
                      const Text('Cool to', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => _adjustTempHigh(context, -1),
                            color: Colors.blue,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${entity.targetTempHigh.toStringAsFixed(1)}°',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => _adjustTempHigh(context, 1),
                            color: Colors.blue,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ] else ...[
                  // Single Target Temp
                  Column(
                    children: [
                      const Text('Target', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => _adjustTemp(context, -1),
                            color: Colors.blue,
                          ),
                          Text(
                            '${entity.targetTemperature.toStringAsFixed(1)}°',
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () => _adjustTemp(context, 1),
                            color: Colors.red,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            // Modes
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'HVAC Mode',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    value: entity.hvacModes.contains(entity.hvacMode) ? entity.hvacMode : null,
                    items: entity.hvacModes.map((mode) {
                      return DropdownMenuItem(value: mode, child: Text(mode.toUpperCase()));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) _setHvacMode(context, val);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Fan Mode',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    value: entity.fanModes.contains(entity.fanMode) ? entity.fanMode : null,
                    items: entity.fanModes.map((mode) {
                      return DropdownMenuItem(value: mode, child: Text(mode.toUpperCase()));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) _setFanMode(context, val);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }

  IconData _getHvacIcon(String mode) {
    switch (mode) {
      case 'heat':
        return Icons.local_fire_department;
      case 'cool':
        return Icons.ac_unit;
      case 'auto':
        return Icons.autorenew;
      case 'off':
      default:
        return Icons.power_settings_new;
    }
  }

  Color _getHvacColor(String mode) {
    switch (mode) {
      case 'heat':
        return Colors.orange;
      case 'cool':
        return Colors.blue;
      case 'auto':
        return Colors.green;
      case 'off':
      default:
        return Colors.grey;
    }
  }
}
