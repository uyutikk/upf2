/// Модель наручных часов.
class Watch {
  final int id;
  final String name;
  final String reference;
  final int year;
  final double caseDiameterMm;
  final int waterResistanceM;
  final int priceUsd;
  final int manufactureId;
  final int movementId;
  final String description;
  final DateTime? deletedAt;

  const Watch({
    required this.id,
    required this.name,
    required this.reference,
    required this.year,
    required this.caseDiameterMm,
    required this.waterResistanceM,
    required this.priceUsd,
    required this.manufactureId,
    required this.movementId,
    required this.description,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  Watch copyWith({
    String? name,
    String? reference,
    int? year,
    double? caseDiameterMm,
    int? waterResistanceM,
    int? priceUsd,
    int? manufactureId,
    int? movementId,
    String? description,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Watch(
      id: id,
      name: name ?? this.name,
      reference: reference ?? this.reference,
      year: year ?? this.year,
      caseDiameterMm: caseDiameterMm ?? this.caseDiameterMm,
      waterResistanceM: waterResistanceM ?? this.waterResistanceM,
      priceUsd: priceUsd ?? this.priceUsd,
      manufactureId: manufactureId ?? this.manufactureId,
      movementId: movementId ?? this.movementId,
      description: description ?? this.description,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }
}
