/// Rutina guardada: una lista ordenada de ejercicios reutilizable.
class Routine {
  const Routine({
    this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.position,
  });

  static const String table = 'routines';

  /// Es null hasta que la base de datos le asigna uno.
  final int? id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int position;

  factory Routine.fromMap(Map<String, Object?> map) {
    return Routine(
      id: map['id'] as int?,
      name: map['name'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      position: map['position'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'position': position,
    };
  }

  Routine copyWith({
    int? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? position,
  }) {
    return Routine(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      position: position ?? this.position,
    );
  }
}
