import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/ha_entity.dart';

class HaWebSocketService extends ChangeNotifier {
  WebSocketChannel? _channel;
  int _messageId = 1;
  bool _isAuthenticated = false;
  bool _isConnected = false;
  String _error = '';

  final Map<String, HaEntity> _climateEntities = {};

  List<HaEntity> get climates => _climateEntities.values.toList()
    ..sort((a, b) => a.friendlyName.compareTo(b.friendlyName));
  
  bool get isConnected => _isConnected;
  bool get isAuthenticated => _isAuthenticated;
  String get error => _error;

  String? _url;
  String? _token;

  void connect(String url, String token) {
    _url = url;
    _token = token;
    _error = '';
    _isAuthenticated = false;
    _isConnected = false;
    _climateEntities.clear();
    notifyListeners();

    // Prepare WebSocket URL
    String wsUrl = url.replaceAll(RegExp(r'^http'), 'ws');
    if (!wsUrl.endsWith('/api/websocket')) {
      wsUrl += '/api/websocket';
    }

    try {
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      _isConnected = true;
      notifyListeners();

      _channel!.stream.listen(_onMessage, onDone: _onDone, onError: _onError);
    } catch (e) {
      _error = e.toString();
      _isConnected = false;
      notifyListeners();
    }
  }

  void disconnect() {
    _channel?.sink.close();
    _channel = null;
    _isConnected = false;
    _isAuthenticated = false;
    notifyListeners();
  }

  void _onMessage(dynamic message) {
    final Map<String, dynamic> data = jsonDecode(message);
    final String type = data['type'];

    switch (type) {
      case 'auth_required':
        _sendAuth();
        break;
      case 'auth_ok':
        _isAuthenticated = true;
        _error = '';
        notifyListeners();
        _getInitialStates();
        _subscribeToStateChanges();
        break;
      case 'auth_invalid':
        _error = 'Invalid token or authentication failed.';
        _isAuthenticated = false;
        disconnect();
        break;
      case 'result':
        if (data['success'] == true && data['result'] is List) {
          // Response from get_states
          final results = data['result'] as List;
          for (var item in results) {
            final entity = HaEntity.fromJson(item as Map<String, dynamic>);
            if (entity.isClimate) {
              _climateEntities[entity.entityId] = entity;
            }
          }
          notifyListeners();
        }
        break;
      case 'event':
        // State change event
        if (data['event'] != null && data['event']['event_type'] == 'state_changed') {
          final eventData = data['event']['data'];
          if (eventData != null && eventData['entity_id'] != null) {
            final String entityId = eventData['entity_id'];
            if (entityId.startsWith('climate.')) {
              final newEntityData = eventData['new_state'];
              if (newEntityData != null) {
                _climateEntities[entityId] = HaEntity.fromJson(newEntityData);
                notifyListeners();
              }
            }
          }
        }
        break;
      default:
        // Other messages
        break;
    }
  }

  void _onDone() {
    _isConnected = false;
    _isAuthenticated = false;
    if (_error.isEmpty) {
      _error = 'Connection closed.';
    }
    notifyListeners();
  }

  void _onError(dynamic error) {
    _error = error.toString();
    _isConnected = false;
    _isAuthenticated = false;
    notifyListeners();
  }

  void _sendMessage(Map<String, dynamic> message) {
    if (_channel != null) {
      _channel!.sink.add(jsonEncode(message));
    }
  }

  void _sendAuth() {
    _sendMessage({
      'type': 'auth',
      'access_token': _token,
    });
  }

  void _getInitialStates() {
    _sendMessage({
      'id': _messageId++,
      'type': 'get_states',
    });
  }

  void _subscribeToStateChanges() {
    _sendMessage({
      'id': _messageId++,
      'type': 'subscribe_events',
      'event_type': 'state_changed',
    });
  }

  // --- Services ---

  void callService(String domain, String service, Map<String, dynamic>? serviceData, {String? targetEntityId}) {
    if (!_isAuthenticated) return;

    final target = targetEntityId != null ? {'entity_id': targetEntityId} : null;

    _sendMessage({
      'id': _messageId++,
      'type': 'call_service',
      'domain': domain,
      'service': service,
      'service_data': serviceData,
      'target': target,
    });
  }

  void setTemperature(String entityId, double temp) {
    callService('climate', 'set_temperature', {'temperature': temp}, targetEntityId: entityId);
  }

  void setTemperatureRange(String entityId, double low, double high) {
    callService('climate', 'set_temperature', {
      'target_temp_low': low,
      'target_temp_high': high,
    }, targetEntityId: entityId);
  }

  void setHvacMode(String entityId, String mode) {
    callService('climate', 'set_hvac_mode', {'hvac_mode': mode}, targetEntityId: entityId);
  }

  void setFanMode(String entityId, String fanMode) {
    callService('climate', 'set_fan_mode', {'fan_mode': fanMode}, targetEntityId: entityId);
  }
}
