import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/ha_entity.dart';
import '../services/ha_websocket_service.dart';
import '../services/settings_service.dart';

class CompactThermostatTile extends StatelessWidget {
  final HaEntity entity;

  const CompactThermostatTile({Key? key, required this.entity}) : super(key: key);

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
        child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.2))),
      ),
      child: Row(
        children: [
          // Left side: Icon, Name, and Current Temp
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Icon(
                  _getHvacIcon(entity.hvacMode),
                  color: _getHvacColor(entity.hvacMode),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entity.friendlyName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Inside: ${entity.currentTemperature.toStringAsFixed(1)}°',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Right side: Target Temp Controls
          Expanded(
            flex: 3,
            child: entity.isDualSetpoint
                ? _buildDualSetpointControls(context)
                : _buildSingleSetpointControls(context),
          ),
        ],
      ),
      ),
      ),
    );
  }

  Widget _buildSingleSetpointControls(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          icon: const Icon(Icons.remove),
          onPressed: () => _adjustTemp(context, -1),
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(4),
          color: Colors.blue,
        ),
        Text(
          '${entity.targetTemperature.toStringAsFixed(1)}°',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _adjustTemp(context, 1),
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(4),
          color: Colors.red,
        ),
      ],
    );
  }

  Widget _buildDualSetpointControls(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Low
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove, size: 16),
                onPressed: () => _adjustTempLow(context, -1),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(2),
                color: Colors.orange,
              ),
              Text(
                'L:${entity.targetTempLow.toStringAsFixed(1)}°',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.add, size: 16),
                onPressed: () => _adjustTempLow(context, 1),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(2),
                color: Colors.orange,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // High
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove, size: 16),
                onPressed: () => _adjustTempHigh(context, -1),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(2),
                color: Colors.blue,
              ),
              Text(
                'H:${entity.targetTempHigh.toStringAsFixed(1)}°',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.add, size: 16),
                onPressed: () => _adjustTempHigh(context, 1),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(2),
                color: Colors.blue,
              ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _getHvacIcon(String mode) {
    switch (mode) {
      case 'heat': return Icons.local_fire_department;
      case 'heat_cool': return Icons.autorenew;
      case 'cool': return Icons.ac_unit;
      case 'auto': return Icons.autorenew;
      case 'off': default: return Icons.power_settings_new;
    }
  }

  Color _getHvacColor(String mode) {
    switch (mode) {
      case 'heat': return Colors.orange;
      case 'heat_cool': return Colors.purple;
      case 'cool': return Colors.blue;
      case 'auto': return Colors.green;
      case 'off': default: return Colors.grey;
    }
  }
}
