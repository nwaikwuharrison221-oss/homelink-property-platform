import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String receiverId;
  final String title;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.receiverId,
    required this.title,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController messageController = TextEditingController();

  final ChatService chatService = ChatService();

  final currentUser = FirebaseAuth.instance.currentUser;

  StreamSubscription<QuerySnapshot>? _messagesSubscription;

@override
void initState() {
  super.initState();
  _listenForUnreadMessages();
}

void _listenForUnreadMessages() {
  if (currentUser == null) return;

  _messagesSubscription = chatService
      .getMessages(widget.chatId)
      .listen((snapshot) async {
    final unreadMessages = snapshot.docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      return data['receiverId'] == currentUser!.uid &&
          data['isRead'] != true;
    }).toList();

    if (unreadMessages.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();

    for (final doc in unreadMessages) {
      batch.update(doc.reference, {'isRead': true});
    }

    try {
      await batch.commit();
    } catch (e) {
      debugPrint('Could not update read receipts: $e');
    }
  });
}

 @override
void dispose() {
  _messagesSubscription?.cancel();
  messageController.dispose();
  super.dispose();
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: chatService.getMessages(widget.chatId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final messages = snapshot.data!.docs;

               
                if (messages.isEmpty) {
                  return const Center(
                    child: Text("No messages yet"),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data =
                        messages[index].data() as Map<String, dynamic>;

                    final bool isMine =
                        data["senderId"] == currentUser?.uid;

                    return Align(
                      alignment: isMine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMine
                              ? Colors.blue
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                data["message"] ?? "",
                                style: TextStyle(
                                  color: isMine
                                      ? Colors.white
                                      : Colors.black,
                                ),
                              ),
                            ),

                            if (isMine) ...[
                              const SizedBox(width: 8),

                              Icon(
                                Icons.done_all,
                                size: 16,
                                color: data["isRead"] == true
                                    ? Colors.lightBlueAccent
                                    : Colors.white70,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          const Divider(height: 1),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      decoration: const InputDecoration(
                        hintText: "Type a message...",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  IconButton(
                    icon: const Icon(
                      Icons.send,
                      color: Colors.blue,
                    ),
                    onPressed: () async {
                      final text = messageController.text.trim();

                      if (text.isEmpty || currentUser == null) {
                        return;
                      }

                      messageController.clear();

                      try {
                        await chatService.sendMessage(
                          chatId: widget.chatId,
                          senderId: currentUser!.uid,
                          receiverId: widget.receiverId,
                          message: text,
                        );
                      } catch (e) {
                        if (!context.mounted) return;

                        messageController.text = text;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Message failed to send: $e"),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
