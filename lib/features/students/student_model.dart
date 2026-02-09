import 'dart:convert';

class Student {
  final int? id;
  final String rollNo;
  final String name;
  final String? embeddingJson;
  final String createdAt;

  const Student({
    this.id,
    required this.rollNo,
    required this.name,
    required this.createdAt,
    this.embeddingJson,
  });

  /* =========================================================
      DB MAP
     ========================================================= */

  Map<String, Object?> toMap() => {
    'id': id,
    'rollNo': rollNo.trim(),
    'name': name.trim(),
    'embedding': embeddingJson,
    'createdAt': createdAt,
  };

  static Student fromMap(Map<String, Object?> m) => Student(
    id: m['id'] as int?,
    rollNo: (m['rollNo'] as String).trim(),
    name: (m['name'] as String).trim(),
    embeddingJson: m['embedding'] as String?,
    createdAt: m['createdAt'] as String,
  );

  /* =========================================================
      HELPERS (🔥 VERY USEFUL)
     ========================================================= */

  /// true if face profile exists
  bool get hasFace => embeddingJson != null && embeddingJson!.isNotEmpty;

  /// decoded embedding list
  List<double>? get embeddingVector {
    if (!hasFace) return null;

    try {
      final decoded = jsonDecode(embeddingJson!);
      if (decoded is! List) return null;

      return decoded
          .whereType<num>()
          .map((e) => e.toDouble())
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  /* =========================================================
      COPY (for updates)
     ========================================================= */

  Student copyWith({
    int? id,
    String? rollNo,
    String? name,
    String? embeddingJson,
    String? createdAt,
  }) {
    return Student(
      id: id ?? this.id,
      rollNo: rollNo ?? this.rollNo,
      name: name ?? this.name,
      embeddingJson: embeddingJson ?? this.embeddingJson,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /* =========================================================
      EQUALITY (better list updates)
     ========================================================= */

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Student &&
          id == other.id &&
          rollNo == other.rollNo &&
          name == other.name;

  @override
  int get hashCode => id.hashCode ^ rollNo.hashCode ^ name.hashCode;

  @override
  String toString() => 'Student($rollNo, $name)';
}
