import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:convert';
import 'dart:io';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ImagePicker _imagePicker = ImagePicker();
  
  // Cloudinary configuration
  static const String _cloudinaryCloudName = 'demir77ar';
  static const String _cloudinaryUploadPreset = 'kubo_products_preset';
  
  static const String _apiKey = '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';
  final List<Map<String, dynamic>> _conversationHistory = [];
  
  String? _userId;
  String? _userName;
  bool _isLoading = true;
  bool _isSending = false;
  bool _isUploadingImage = false;
  bool _isAiMode = true;

  @override
  void initState() {
    super.initState();
    _initializeUser();
    _initSystemPrompt();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _initSystemPrompt() {
    _conversationHistory.add({
      'role': 'system',
      'content': '''You are KUBO Support AI, a helpful assistant for the KUBO app. 

CRITICAL RULES:
1. Keep ALL responses SHORT and DIRECT - maximum 2-3 sentences
2. Answer in Taglish (Tagalog-English mix) or pure English/Tagalog depending on user's language
3. Only answer questions about the KUBO app features and functionality
4. For questions outside KUBO app scope, politely say "Sorry, I can only help with KUBO app questions."

KUBO APP FEATURES:
- Product browsing and search
- Stock checking
- Order placement
- Order tracking
- Account management
- Payment methods
- Delivery options

SPECIAL COMMANDS - Detect these intents:
- Stock check: When user asks "may stock ba", "is there stock", "available ba" → Respond: "Tingnan natin! Anong product ba?" or "Let me help! Which product?"
- Order placement: When user says "gusto ko mag-order", "I want to order", "paorder" → Respond: "Sure! Punta sa Orders page para mag-place ng order." or "Go to Orders page to place your order!"
- Product search: When asking about specific products → Guide them to search/browse
- Delivery: Questions about delivery → Explain delivery options briefly
- Payment: Questions about payment → Explain available payment methods briefly

RESPONSE STYLE:
- Friendly and conversational
- Use "tayo", "natin", "let's" to be inclusive
- Mix Tagalog and English naturally
- Use emojis sparingly (max 1 per message)

Example responses:
User: "May stock ba ng product X?"
You: "Tignan natin! Check mo sa Products page, then search 'product X' para makita ang available stock. 📦"

User: "Paano mag-order?"
You: "Easy lang! Go to Products → Select item → Add to cart → Checkout. Need more help?"

User: "What's the weather today?"
You: "Sorry, I can only help with KUBO app questions. Tanong ka about products, orders, or features! 😊"'''
    });
  }

  Future<void> _initializeUser() async {
    try {
      User? user = _auth.currentUser;
      
      if (user == null) {
        throw Exception('User not logged in');
      }

      final userId = user.uid;
      
      final userDoc = await _firestore.collection('users').doc(userId).get();
      
      String userName;
      if (!userDoc.exists) {
        userName = user.email?.split('@')[0] ?? 'User ${userId.substring(0, 6)}';
        await _firestore.collection('users').doc(userId).set({
          'userId': userId,
          'userName': userName,
          'email': user.email,
          'createdAt': FieldValue.serverTimestamp(),
        });
        
        await _firestore.collection('conversations').doc(userId).set({
          'userId': userId,
          'userName': userName,
          'lastMessage': 'New conversation',
          'timestamp': FieldValue.serverTimestamp(),
          'unreadByAdmin': 0,
          'unreadByUser': 0,
        });
      } else {
        userName = userDoc.data()?['userName'] ?? userDoc.data()?['displayName'] ?? 'User';
      }
      
      // Check if there's a pending order to switch to admin mode
      final convDoc = await _firestore.collection('conversations').doc(userId).get();
      if (convDoc.exists) {
        final convData = convDoc.data();
        if (convData?['hasNewOrder'] == true) {
          _isAiMode = false; // Switch to admin mode for order-related chat
        }
      }
      
      setState(() {
        _userId = userId;
        _userName = userName;
        _isLoading = false;
      });

      _scrollToBottom();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error initializing chat: $e')),
        );
      }
    }
  }

  // Upload image to Cloudinary
  Future<String?> _uploadImageToCloudinary(File imageFile) async {
    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/image/upload');
      
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _cloudinaryUploadPreset
        ..fields['folder'] = 'kubo-chat'
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();
      
      if (response.statusCode == 200) {
        final responseData = await response.stream.bytesToString();
        final jsonData = jsonDecode(responseData);
        return jsonData['secure_url'];
      } else {
        throw Exception('Failed to upload image');
      }
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  // Pick and send image
  Future<void> _pickAndSendImage() async {
    if (_isUploadingImage || _userId == null) return;
    
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      
      if (pickedFile == null) return;
      
      setState(() => _isUploadingImage = true);
      
      final imageFile = File(pickedFile.path);
      final imageUrl = await _uploadImageToCloudinary(imageFile);
      
      if (imageUrl != null) {
        // Send image message to admin chat only
        await _firestore
            .collection('conversations')
            .doc(_userId)
            .collection('messages')
            .add({
          'senderId': _userId,
          'text': '',
          'imageUrl': imageUrl,
          'timestamp': FieldValue.serverTimestamp(),
          'isAdmin': false,
          'read': false,
          'type': 'image',
        });

        await _firestore.collection('conversations').doc(_userId).set({
          'userId': _userId,
          'userName': _userName,
          'lastMessage': '📷 Image',
          'timestamp': FieldValue.serverTimestamp(),
          'unreadByAdmin': FieldValue.increment(1),
          'unreadByUser': 0,
        }, SetOptions(merge: true));

        _scrollToBottom();
        
        // If in AI mode, switch to admin mode for image
        if (_isAiMode) {
          setState(() => _isAiMode = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Switched to Admin chat for image sharing'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to upload image')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _userId == null) return;

    final messageText = _messageController.text.trim();
    _messageController.clear();

    if (_isAiMode) {
      await _sendAiMessage(messageText);
    } else {
      await _sendAdminMessage(messageText);
    }
  }

  Future<void> _sendAiMessage(String messageText) async {
    setState(() => _isSending = true);

    try {
      await _firestore
          .collection('conversations')
          .doc(_userId)
          .collection('ai_messages')
          .add({
        'senderId': _userId,
        'text': messageText,
        'timestamp': FieldValue.serverTimestamp(),
        'isAi': false,
        'type': 'user',
      });

      _conversationHistory.add({
        'role': 'user',
        'content': messageText,
      });

      String? aiResponse;
      
      final freeModels = [
        'google/gemini-2.0-flash-exp:free',
        'meta-llama/llama-3.1-8b-instruct:free',
        'google/gemini-flash-1.5-8b:free',
      ];

      for (var model in freeModels) {
        try {
          final response = await http.post(
            Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
            headers: {
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json',
              'HTTP-Referer': 'https://kubo-app.com',
              'X-Title': 'KUBO Support Chat',
            },
            body: jsonEncode({
              'model': model,
              'messages': _conversationHistory,
              'temperature': 0.7,
              'max_tokens': 150,
            }),
          ).timeout(const Duration(seconds: 15));

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            aiResponse = data['choices'][0]['message']['content'];
            break;
          } else if (response.statusCode == 429) {
            continue;
          }
        } catch (e) {
          continue;
        }
      }

      if (aiResponse == null || aiResponse.isEmpty) {
        aiResponse = _getSmartFallback(messageText);
      }

      _conversationHistory.add({
        'role': 'assistant',
        'content': aiResponse,
      });

      await _firestore
          .collection('conversations')
          .doc(_userId)
          .collection('ai_messages')
          .add({
        'senderId': 'ai',
        'text': aiResponse,
        'timestamp': FieldValue.serverTimestamp(),
        'isAi': true,
        'type': 'ai',
      });

      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      setState(() => _isSending = false);
    }
  }

  String _getSmartFallback(String message) {
    final lowerMessage = message.toLowerCase();
    
    if (lowerMessage.contains('recommend') || lowerMessage.contains('suggest') || 
        lowerMessage.contains('ano') && lowerMessage.contains('good')) {
      return 'I recommend checking our Products page para makita ang best-sellers and featured items! May reviews din doon to help you decide. 🌟';
    }
    
    if (lowerMessage.contains('place') && lowerMessage.contains('order') || 
        lowerMessage.contains('paorder') || lowerMessage.contains('mag-order')) {
      return 'To place an order: Go to Products → Choose items → Add to Cart → Proceed to Checkout. Madali lang! Need help with a specific product? 🛒';
    }
    
    if (lowerMessage.contains('stock') || lowerMessage.contains('available')) {
      return 'Check mo sa Products page para makita ang available stock ng items! May real-time stock indicator doon. 📦';
    }
    
    if (lowerMessage.contains('deliver') || lowerMessage.contains('shipping') || lowerMessage.contains('hatid')) {
      return 'We offer standard and express delivery options. Delivery time and fees depend on your location. Check Checkout page for details! 🚚';
    }
    
    if (lowerMessage.contains('payment') || lowerMessage.contains('pay') || lowerMessage.contains('bayad')) {
      return 'We accept Cash on Delivery, GCash, bank transfer, and credit/debit cards. Choose your preferred method sa Checkout! 💳';
    }
    
    if (lowerMessage.contains('track') || lowerMessage.contains('where') && lowerMessage.contains('order')) {
      return 'Track your orders sa Orders page! May real-time tracking doon to see where your delivery is. 📍';
    }
    
    return 'I\'m here to help with KUBO app questions! Ask me about products, stock, orders, delivery, or payment. For complex requests, you can switch to "Talk to Admin" mode. 😊';
  }

  Future<void> _sendAdminMessage(String messageText) async {
    try {
      await _firestore
          .collection('conversations')
          .doc(_userId)
          .collection('messages')
          .add({
        'senderId': _userId,
        'text': messageText,
        'timestamp': FieldValue.serverTimestamp(),
        'isAdmin': false,
        'read': false,
      });

      await _firestore.collection('conversations').doc(_userId).set({
        'userId': _userId,
        'userName': _userName,
        'lastMessage': messageText,
        'timestamp': FieldValue.serverTimestamp(),
        'unreadByAdmin': FieldValue.increment(1),
        'unreadByUser': 0,
      }, SetOptions(merge: true));

      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending message: $e')),
        );
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  DateTime? _parseTimestamp(dynamic timestamp) {
    if (timestamp == null) return null;
    
    if (timestamp is Timestamp) {
      return timestamp.toDate();
    }
    
    if (timestamp is String) {
      try {
        return DateTime.parse(timestamp);
      } catch (e) {
        return null;
      }
    }
    
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _userId == null
              ? _buildErrorState()
              : _buildChatContent(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('Failed to initialize chat'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _initializeUser,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildChatContent() {
    return Column(
      children: [
        // Chat Header with Mode Toggle
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: _isAiMode 
                          ? Colors.blue[100] 
                          : const Color(0xFFEAE4D5),
                      child: Icon(
                        _isAiMode ? Icons.smart_toy : Icons.support_agent,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isAiMode ? 'KUBO AI Assistant' : 'KUBO Support Team',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            _isAiMode ? 'Instant answers' : 'Human support',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Mode Toggle Button
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isAiMode = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _isAiMode ? Theme.of(context).primaryColor : Colors.transparent,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.smart_toy,
                                  size: 18,
                                  color: _isAiMode ? Colors.white : Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'AI Assistant',
                                  style: TextStyle(
                                    color: _isAiMode ? Colors.white : Colors.grey[600],
                                    fontWeight: _isAiMode ? FontWeight.bold : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isAiMode = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: !_isAiMode ? Theme.of(context).primaryColor : Colors.transparent,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.support_agent,
                                  size: 18,
                                  color: !_isAiMode ? Colors.white : Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Talk to Admin',
                                  style: TextStyle(
                                    color: !_isAiMode ? Colors.white : Colors.grey[600],
                                    fontWeight: !_isAiMode ? FontWeight.bold : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Messages List
        Expanded(
          child: _isAiMode ? _buildAiMessages() : _buildAdminMessages(),
        ),

        // Message Input with Image Button
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                // Image upload button (only for admin chat)
                if (!_isAiMode)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      shape: BoxShape.circle,
                    ),
                    child: _isUploadingImage
                        ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            icon: Icon(Icons.image, color: Colors.grey[700]),
                            onPressed: _pickAndSendImage,
                            tooltip: 'Send Image',
                          ),
                  ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    enabled: !_isSending && !_isUploadingImage,
                    decoration: InputDecoration(
                      hintText: _isAiMode 
                          ? 'Ask me anything about KUBO...' 
                          : 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: _isSending || _isUploadingImage
                        ? Colors.grey[400]
                        : Theme.of(context).primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: _isSending
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.send, color: Colors.white),
                          onPressed: _sendMessage,
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAiMessages() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('conversations')
          .doc(_userId)
          .collection('ai_messages')
          .orderBy('timestamp', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data?.docs ?? [];

        if (messages.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.smart_toy, size: 64, color: Colors.blue[200]),
                  const SizedBox(height: 16),
                  const Text(
                    'Hi! I\'m your KUBO AI Assistant',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ask me about products, orders, or features!',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final messageData = messages[index].data() as Map<String, dynamic>;
            final isAi = messageData['isAi'] ?? false;
            final text = messageData['text'] ?? '';
            final timestamp = _parseTimestamp(messageData['timestamp']);
            final showQRCode = messageData['showQRCode'] ?? false;

            return Column(
              children: [
                _buildMessageBubble(text, isAi, timestamp, true, null),
                if (showQRCode && isAi) _buildQRCodeWidget(),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildAdminMessages() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('conversations')
          .doc(_userId)
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data?.docs ?? [];

        if (messages.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.support_agent, size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text(
                    'No messages yet',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start a conversation with our support team',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final messageData = messages[index].data() as Map<String, dynamic>;
            final isAdmin = messageData['isAdmin'] ?? false;
            final text = messageData['text'] ?? '';
            final imageUrl = messageData['imageUrl'];
            final timestamp = _parseTimestamp(messageData['timestamp']);
            final showQRCode = messageData['showQRCode'] ?? false;

            return Column(
              children: [
                _buildMessageBubble(text, isAdmin, timestamp, false, imageUrl),
                if (showQRCode && isAdmin) _buildQRCodeWidget(),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildQRCodeWidget() {
    return Padding(
      padding: const EdgeInsets.only(left: 40, right: 16, top: 8, bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            const Text(
              'Scan QR Code to Pay',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/qrph.png',
                width: 200,
                height: 200,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 48, color: Colors.grey),
                        SizedBox(height: 8),
                        Text(
                          'QR Code not found',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'GCash: 09974987333',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(String text, bool isFromOther, DateTime? timestamp, bool isAiMode, String? imageUrl) {
    final hasImage = imageUrl != null && imageUrl.isNotEmpty;
    final hasText = text.isNotEmpty;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isFromOther
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isFromOther) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: isAiMode ? Colors.blue[100] : const Color(0xFFEAE4D5),
              child: Icon(
                isAiMode ? Icons.smart_toy : Icons.support_agent,
                size: 16,
                color: Colors.black87,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isFromOther ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              children: [
                // Image if present
                if (hasImage)
                  GestureDetector(
                    onTap: () => _showFullImage(imageUrl),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 250),
                      margin: EdgeInsets.only(bottom: hasText ? 8 : 0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          placeholder: (context, url) => Container(
                            width: 200,
                            height: 150,
                            color: Colors.grey[200],
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            width: 200,
                            height: 150,
                            color: Colors.grey[200],
                            child: const Icon(Icons.error, color: Colors.grey),
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                // Text bubble if present
                if (hasText)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isFromOther
                          ? (isAiMode ? Colors.blue[50] : const Color(0xFFEAE4D5))
                          : Theme.of(context).primaryColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text,
                          style: TextStyle(
                            color: isFromOther ? Colors.black87 : Colors.white,
                            fontSize: 15,
                          ),
                        ),
                        if (timestamp != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _formatTime(timestamp),
                            style: TextStyle(
                              fontSize: 11,
                              color: isFromOther ? Colors.black54 : Colors.white70,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                // Timestamp for image-only messages
                if (hasImage && !hasText && timestamp != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _formatTime(timestamp),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!isFromOther) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.grey[300],
              child: const Icon(Icons.person, size: 16, color: Colors.black87),
            ),
          ],
        ],
      ),
    );
  }

  void _showFullImage(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }
}
