import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/local_note.dart';
import '../objectbox.g.dart'; // Build runner se generate hui file
import 'gemini_chat_service.dart';

class LocalVectorDBManager {
  late final Store _store;
  late final Box<LocalNote> _noteBox;
  final GeminiChatService chatService;

  LocalVectorDBManager({required this.chatService});

  // DB Initialize
  Future<void> init() async {
    final docsDir = await getApplicationDocumentsDirectory();
    // Open store in mobile storage directory
    _store = await openStore(directory: '${docsDir.path}/objectbox_notes');
    _noteBox = _store.box<LocalNote>();
  }

  // 1. Note + Vector ko Local DB me Save karna
  Future<void> saveNote(String title, String content) async {
    // Gemini se 3072 dimension vector generate
    final embedding = await chatService.getEmbedding(content);

    final note = LocalNote(
      title: title,
      content: content,
      embedding: embedding,
    );

    int id = _noteBox.put(note);
    print("✅ Saved Note ID: $id in Local DB!");
  }

  // 2. Ultra-Fast HNSW Vector Search (Local Database)
  Future<List<LocalNote>> searchLocalNotes(String query) async {
    final queryEmbedding = await chatService.getEmbedding(query);

    // ObjectBox HNSW Nearest Neighbor Search Query
    final queryBuilder = _noteBox.query(
        LocalNote_.embedding.nearestNeighborsF32(queryEmbedding, 2) // Top 2 Nearest Matches
    ).build();

    final results = queryBuilder.find();
    queryBuilder.close();

    return results;
  }

  // RAG Prompt System with ObjectBox
  Future<String> askAIWithLocalRAG(String userQuery) async {
    final topNotes = await searchLocalNotes(userQuery);

    if (topNotes.isEmpty) {
      return "Koi local notes nahi mile.";
    }

    final topNote = topNotes.first;

    final String ragPrompt = '''
You are a Smart Notes Assistant. Answer the question using ONLY the provided local note context. 
If the information is not in the context, say "I don't have this in your saved notes."

--- LOCAL NOTE CONTEXT ---
Title: ${topNote.title}
Content: ${topNote.content}
-------------------------

User Question: $userQuery
''';

    return await chatService.sendMessage(ragPrompt);
  }

  void closeDB() {
    _store.close();
  }
}