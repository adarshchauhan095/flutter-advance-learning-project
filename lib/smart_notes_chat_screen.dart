import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'models/note.dart';
import 'services/gemini_chat_service.dart';
import 'services/local_vector_db.dart';
import 'services/vector_search_manager.dart';

class SmartNotesChatScreen extends StatefulWidget {
  const SmartNotesChatScreen({super.key});

  @override
  State<SmartNotesChatScreen> createState() => _SmartNotesChatScreenState();
}

class _SmartNotesChatScreenState extends State<SmartNotesChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];
  late final GeminiChatService _chatService;
  bool _isLoading = false;

  String get _geminiApiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  @override
  void initState() {
    super.initState();
    testObjectBoxRAG();
    _chatService = GeminiChatService(
      apiKey: _geminiApiKey,
    );
  }

  void testSemanticSearch() async {
    final chatService = GeminiChatService(apiKey: _geminiApiKey);
    final manager = VectorSearchManager(chatService: chatService);

    print("Adding Dummy Notes...");

    // Adding 3 dummy notes
    await manager.addNote(
        "State Mgmt",
        "Provider and Riverpod are excellent tools for managing state in Flutter apps."
    );

    await manager.addNote(
        "Food",
        "I love eating Italian pizza and pasta on weekend evenings."
    );

    await manager.addNote(
        "App Performance",
        "Reducing unnecessary widget rebuilds improves frame rate and smooth UI rendering."
    );

    print("\n--- Testing Search ---");

    // User Search Query (Keywords don't match directly with Note 1 content)
    String userQuery = "How to handle UI application state?";
    print("User Query: '$userQuery'\n");

    final results = await manager.searchNotes(userQuery);

    for (var result in results) {
      Note note = result['note'];
      double score = result['score'];
      print("Score: ${(score * 100).toStringAsFixed(2)}% | Title: ${note.title} | Content: ${note.content}");
    }
  }

  void testRAGSystem() async {
    // 1. Set up service & Vector Manager
    final chatService = GeminiChatService(apiKey: _geminiApiKey);
    final manager = VectorSearchManager(chatService: chatService);

    // 2. Add Dummy Notes
    await manager.addNote(
        "State Mgmt",
        "Provider and Riverpod are excellent tools for managing state in Flutter apps."
    );
    await manager.addNote(
        "Food",
        "I love eating Italian pizza and pasta on weekend evenings."
    );

    print("\n--- Testing RAG Question 1 ---");
    String q1 = "What tools are recommended for state management?";
    print("User: $q1");
    String ans1 = await chatService.askAIWithRAG(userQuery: q1, vectorManager: manager);
    print("AI Response:\n$ans1\n");

    print("\n--- Testing RAG Question 2 (Not in notes) ---");
    String q2 = "What is the capital of France?";
    print("User: $q2");
    String ans2 = await chatService.askAIWithRAG(userQuery: q2, vectorManager: manager);
    print("AI Response:\n$ans2\n");
  }

  void testObjectBoxRAG() async {
    final chatService = GeminiChatService(
      apiKey: _geminiApiKey,
    );

    final localManager = LocalVectorDBManager(chatService: chatService);
    await localManager.init();

    print("\n--- Saving Notes to Local ObjectBox DB ---");
    await localManager.saveNote(
        "Flutter Architecture",
        "GetX and BLoC are popular architectural patterns in Flutter for state and dependency management."
    );

    await localManager.saveNote(
        "Workout Plan",
        "Leg day includes squats, lunges, and leg press exercises."
    );

    print("\n--- Testing Local Vector Search & RAG ---");
    String question = "Which architecture options are used in Flutter?";
    print("Question: $question");

    String response = await localManager.askAIWithLocalRAG(question);
    print("\nAI RAG Answer:\n$response");
  }

  void _handleSubmitted() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isLoading) return;

    _controller.clear();
    setState(() {
      _messages.add({'sender': 'user', 'text': text});
      _isLoading = true;
    });

    // Call REST API
    final responseText = await _chatService.sendMessage(text);

    setState(() {
      _messages.add({'sender': 'ai', 'text': responseText});
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartNotes AI Assistant'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['sender'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.blueAccent : Colors.grey[800],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    child: Text(
                      msg['text'] ?? '',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.black12,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Ask SmartNotes AI...',
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _handleSubmitted(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _handleSubmitted,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}