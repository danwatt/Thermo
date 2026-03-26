class HaEntity {
  final String entityId;
  final String state;
  final Map<String, dynamic> attributes;

  HaEntity({
    required this.entityId,
    required this.state,
    required this.attributes,
  });

  factory HaEntity.fromJson(Map<String, dynamic> json) {
    return HaEntity(
      entityId: json['entity_id'] as String,
      state: json['state'] as String,
      attributes: json['attributes'] as Map<String, dynamic>? ?? {},
    );
  }

  // Helper properties for climate entities
  bool get isClimate => entityId.startsWith('climate.');

  String get friendlyName => attributes['friendly_name'] as String? ?? entityId;
  
  double get currentTemperature {
    final temp = attributes['current_temperature'];
    if (temp is int) return temp.toDouble();
    if (temp is double) return temp;
    return 0.0;
  }

  double get targetTemperature {
    final temp = attributes['temperature'];
    if (temp is int) return temp.toDouble();
    if (temp is double) return temp;
    return 0.0;
  }

  double get targetTempLow {
    final temp = attributes['target_temp_low'];
    if (temp is int) return temp.toDouble();
    if (temp is double) return temp;
    return 0.0;
  }

  double get targetTempHigh {
    final temp = attributes['target_temp_high'];
    if (temp is int) return temp.toDouble();
    if (temp is double) return temp;
    return 0.0;
  }

  bool get isDualSetpoint {
    return attributes['target_temp_low'] != null && attributes['target_temp_high'] != null;
  }

  String get hvacMode => state;
  List<String> get hvacModes => List<String>.from(attributes['hvac_modes'] ?? []);
  
  String get fanMode => attributes['fan_mode'] as String? ?? 'auto';
  List<String> get fanModes => List<String>.from(attributes['fan_modes'] ?? []);
}
