import 'package:objectbox/objectbox.dart';

@Entity()
class LocalNote {
  @Id()
  int id = 0;

  String title;
  String content;

  // ObjectBox natively 3072 dimensions ya Float32List ko HNSW index se query karta hai
  @Property(type: PropertyType.floatVector)
  @HnswIndex(dimensions: 3072) // Same as Gemini 3072 dims
  List<double>? embedding;

  LocalNote({
    this.id = 0,
    required this.title,
    required this.content,
    this.embedding,
  });
}