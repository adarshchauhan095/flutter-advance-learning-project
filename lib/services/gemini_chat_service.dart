import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/note.dart';
import 'vector_search_manager.dart';

class GeminiChatService {
  final String apiKey;

  GeminiChatService({required this.apiKey});

  Future<String> sendMessage(String userMessage) async {
    // Exactly same URL structure as your working cURL
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent',
    );

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'X-goog-api-key': apiKey, // Same header as cURL
        },
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {"text": userMessage}
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Extracting AI response text from JSON
        return data['candidates'][0]['content']['parts'][0]['text'];
      } else {
        return 'Error ${response.statusCode}: ${response.body}';
      }
    } catch (e) {
      return 'Failed to connect: $e';
    }
  }

  // Method to convert text into Vector Embeddings
  Future<List<double>> getEmbedding(String text) async {
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-embedding-2:embedContent',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'X-goog-api-key': apiKey,
      },
      body: jsonEncode({
        "model": "models/text-embedding-004",
        "content": {
          "parts": [
            {"text": text}
          ]
        }
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // Extracting vector list from response
      List<dynamic> values = data['embedding']['values'];
      return values.map((e) => (e as num).toDouble()).toList();
    } else {
      throw Exception('Failed to get embedding: ${response.body}');
    }
  }

  Future<String> askAIWithRAG({
    required String userQuery,
    required VectorSearchManager vectorManager,
  }) async {
    // 1. Step A: Vector DB se top relevant notes search karo
    final searchResults = await vectorManager.searchNotes(userQuery);

    if (searchResults.isEmpty) {
      return "Koi relevant notes nahi mile.";
    }

    // Top matching note aur uska score pick karo
    final topMatch = searchResults.first;
    final Note topNote = topMatch['note'];
    final double matchScore = topMatch['score'];

    // Agar similarity match bohot low hai (e.g., < 40%), to alert kar do
    if (matchScore < 0.40) {
      return "Aapke saved notes me isse related koi exact info nahi mili.";
    }

    // 2. Step B: Prompt Injecting (Context Building)
    // Hum User Query ke sath Note ki Details AI ko bhejte hain (Augmented Generation)
    final String ragPrompt = '''
You are an intelligent Assistant for a Smart Notes app. 
Answer the user's question ONLY using the provided Note Context below. 
If the information is not in the context, say "I don't have this in your saved notes."

--- NOTE CONTEXT ---
Title: ${topNote.title}
Content: ${topNote.content}
--------------------

User Question: $userQuery
''';

    // 3. Step C: Gemini REST API Call
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'X-goog-api-key': apiKey,
      },
      body: jsonEncode({
        "contents": [
          {
            "parts": [
              {"text": ragPrompt}
            ]
          }
        ]
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['candidates'][0]['content']['parts'][0]['text'];
    } else {
      return 'Error in RAG: ${response.statusCode}';
    }
  }

}