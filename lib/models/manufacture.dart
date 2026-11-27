/// Модель часовой мануфактуры.
class Manufacture {
  final int id;
  final String name;
  final String country;
  final int foundedYear;
  final int collectionsCount;
  final String description;
  final DateTime? deletedAt;

  const Manufacture({
    required this.id,
    required this.name,
    required this.country,
    required this.foundedYear,
    required this.collectionsCount,
    required this.description,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  Manufacture copyWith({
    String? name,
    String? country,
    int? foundedYear,
    int? collectionsCount,
    String? description,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Manufacture(
      id: id,
      name: name ?? this.name,
      country: country ?? this.country,
      foundedYear: foundedYear ?? this.foundedYear,
      collectionsCount: collectionsCount ?? this.collectionsCount,
      description: description ?? this.description,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }
}
