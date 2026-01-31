import 'package:hive/hive.dart';

class Breed {
  final String breed;
  final String country;
  final String origin;
  final String coat;
  final String pattern;

  Breed({
    required this.breed,
    required this.country,
    required this.origin,
    required this.coat,
    required this.pattern,
  });

  factory Breed.fromJson(Map<String, dynamic> json) {
    return Breed(
      breed: json['breed'] ?? '',
      country: json['country'] ?? '',
      origin: json['origin'] ?? '',
      coat: json['coat'] ?? '',
      pattern: json['pattern'] ?? '',
    );
  }
}

class BreedAdapter extends TypeAdapter<Breed> {
  @override
  final int typeId = 0;

  @override
  Breed read(BinaryReader reader) {
    return Breed(
      breed: reader.readString(),
      country: reader.readString(),
      origin: reader.readString(),
      coat: reader.readString(),
      pattern: reader.readString(),
    );
  }

  @override
  void write(BinaryWriter writer, Breed obj) {
    writer.writeString(obj.breed);
    writer.writeString(obj.country);
    writer.writeString(obj.origin);
    writer.writeString(obj.coat);
    writer.writeString(obj.pattern);
  }
}
