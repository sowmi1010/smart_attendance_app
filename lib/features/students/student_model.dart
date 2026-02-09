class Student {
  final int? id;
  final String rollNo;
  final String name;
  final String? embeddingJson;
  final String createdAt;

  Student({
    this.id,
    required this.rollNo,
    required this.name,
    required this.createdAt,
    this.embeddingJson,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'rollNo': rollNo,
    'name': name,
    'embedding': embeddingJson,
    'createdAt': createdAt,
  };

  static Student fromMap(Map<String, Object?> m) => Student(
    id: (m['id'] as int?) ?? 0,
    rollNo: (m['rollNo'] as String),
    name: (m['name'] as String),
    embeddingJson: (m['embedding'] as String?),
    createdAt: (m['createdAt'] as String),
  );
}
