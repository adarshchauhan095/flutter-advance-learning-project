import 'dart:math';
import '../models/note.dart';
import 'gemini_chat_service.dart'; // Apni Gemini Service

class VectorSearchManager {
  final GeminiChatService chatService;
  final List<Note> _notesRepository = [];

  VectorSearchManager({required this.chatService});

  // 1. Save Note and Generate its Embedding
  Future<void> addNote(String title, String content) async {
    // Generate embedding for content
    final embedding = await chatService.getEmbedding(content);

    final note = Note(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      content: content,
      embedding: embedding,
    );

    _notesRepository.add(note);
    print("Note added with ${embedding.length} dimension vectors!");
  }

  // 2. Cosine Similarity Algorithm (Jo humne seekha tha)
  double _cosineSimilarity(List<double> vectorA, List<double> vectorB) {
    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (int i = 0; i < vectorA.length; i++) {
      dotProduct += vectorA[i] * vectorB[i];
      normA += vectorA[i] * vectorA[i];
      normB += vectorB[i] * vectorB[i];
    }

    if (normA == 0 || normB == 0) return 0.0;
    return dotProduct / (sqrt(normA) * sqrt(normB));
  }

  // 3. Search Relevant Note based on Meaning (Semantic Search)
  Future<List<Map<String, dynamic>>> searchNotes(String query) async {
    if (_notesRepository.isEmpty) return [];

    // Step A: Convert Search Query to Vector
    final queryEmbedding = await chatService.getEmbedding(query);

    List<Map<String, dynamic>> searchResults = [];

    // Step B: Compare query vector with all saved notes
    for (var note in _notesRepository) {
      if (note.embedding != null) {
        double score = _cosineSimilarity(queryEmbedding, note.embedding!);
        searchResults.add({
          'note': note,
          'score': score, // Match Percentage (0.0 to 1.0)
        });
      }
    }

    // Step C: Sort results descending (Highest score first)
    searchResults.sort((a, b) => b['score'].compareTo(a['score']));

    return searchResults;
  }
}