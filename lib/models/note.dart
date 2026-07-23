class Note {
  final String id;
  final String title;
  final String content;
  List<double>? embedding; // 768 floating numbers representing meaning

  Note({
    required this.id,
    required this.title,
    required this.content,
    this.embedding,
  });
}