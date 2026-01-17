import 'dart:io';
import 'package:flutter/material.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/matrix_service.dart';
import 'call_screen.dart';

class ChatScreen extends StatefulWidget {
  final Room room;
  const ChatScreen({super.key, required this.room});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  Timeline? _timeline;

  @override
  void initState() {
    super.initState();
    _initTimeline();
    _scrollController.addListener(_onScroll);
  }

  Future<void> _initTimeline() async {
    final t = await widget.room.getTimeline();
    if (mounted) {
      setState(() {
        _timeline = t;
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _timeline?.requestHistory();
    }
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;
    widget.room.sendTextEvent(_messageController.text.trim());
    _messageController.clear();
    widget.room.setTyping(false);
  }

  void _onTyping(String text) {
    widget.room.setTyping(text.isNotEmpty);
  }

  Future<void> _startCall(bool video) async {
    final matrixService = context.read<MatrixService>();
    
    // Request permissions (only on supported platforms)
    if (Platform.isAndroid || Platform.isIOS || Platform.isWindows || Platform.isMacOS) {
      final permissions = [
        Permission.microphone,
        if (video) Permission.camera,
      ];
      
      for (final permission in permissions) {
        final status = await permission.request();
        if (status != PermissionStatus.granted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${permission.toString()} is required for calls')),
            );
          }
          return;
        }
      }
    }

    try {
      await matrixService.startCall(widget.room, video: video);
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CallScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start call: $e')),
        );
      }
    }
  }

  Future<void> _sendFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.single.path != null) {
      final file = result.files.single;
      final bytes = await XFile(file.path!).readAsBytes();
      widget.room.sendFileEvent(
        MatrixFile(
          bytes: bytes,
          name: file.name,
        ),
      );
    }
  }

  Future<void> _sendImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      final matrixImageFile = await MatrixImageFile.create(
        bytes: bytes,
        name: image.name,
      );
      widget.room.sendFileEvent(matrixImageFile);
    }
  }

  void _showMembers(BuildContext context) async {
    await widget.room.requestParticipants();
    final members = widget.room.getParticipants();
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (context) => ListView.builder(
        itemCount: members.length,
        itemBuilder: (context, index) {
          final member = members[index];
          return ListTile(
            leading: CircleAvatar(child: Text(member.displayName?[0] ?? '?')),
            title: Text(member.displayName ?? member.id),
            subtitle: Text(member.membership.name),
          );
        },
      ),
    );
  }

  Future<void> _deleteMessage(Event event) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Message'),
        content: const Text('Are you sure you want to delete this message?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await event.redactEvent();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete message: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = context.read<MatrixService>().client!;
    final timeline = _timeline;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.room.getLocalizedDisplayname()),
            StreamBuilder(
              stream: widget.room.client.onSync.stream,
              builder: (context, snapshot) {
                final typingUsers = widget.room.typingUsers.where((u) => u.id != client.userID).toList();
                if (typingUsers.isEmpty) return const SizedBox.shrink();
                return Text(
                  '${typingUsers.length} user(s) typing...',
                  style: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic),
                );
              },
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () => _startCall(false),
          ),
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () => _startCall(true),
          ),
          IconButton(
            icon: const Icon(Icons.people),
            onPressed: () => _showMembers(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: timeline == null
                ? const Center(child: CircularProgressIndicator())
                : StreamBuilder(
                    stream: widget.room.client.onSync.stream.where((s) => s.rooms?.join?.containsKey(widget.room.id) ?? false),
                    builder: (context, snapshot) {
                      final events = timeline.events;
                      return ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        itemCount: events.length,
                        itemBuilder: (context, index) {
                          final event = events[index];
                          if (event.type != EventTypes.Message && !event.redacted) return const SizedBox.shrink();

                          final isMe = event.senderId == client.userID;
                          final senderName = event.senderFromMemoryOrFallback.displayName ?? event.senderId;
                          final time = DateFormat('HH:mm').format(event.originServerTs);

                          return GestureDetector(
                            onLongPress: isMe && !event.redacted ? () => _deleteMessage(event) : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: Column(
                                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                children: [
                                  if (!isMe)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 12, bottom: 2),
                                      child: Text(
                                        senderName,
                                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  Container(
                                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
                                    decoration: BoxDecoration(
                                      color: isMe 
                                        ? Theme.of(context).colorScheme.primaryContainer 
                                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(16),
                                        topRight: const Radius.circular(16),
                                        bottomLeft: Radius.circular(isMe ? 16 : 4),
                                        bottomRight: Radius.circular(isMe ? 4 : 16),
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (event.redacted)
                                          const Text(
                                            'Message deleted',
                                            style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                                          )
                                        else if (event.content['msgtype'] == 'm.image')
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: MatrixImageWidget(
                                              event: event,
                                              client: client,
                                              width: 300,
                                              height: 300,
                                            ),
                                          )
                                        else
                                          Text(
                                            event.content['body']?.toString() ?? '',
                                            style: TextStyle(
                                              color: isMe 
                                                ? Theme.of(context).colorScheme.onPrimaryContainer 
                                                : Theme.of(context).colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        const SizedBox(height: 4),
                                        Text(
                                          time,
                                          style: TextStyle(
                                            fontSize: 9, 
                                            color: (isMe 
                                              ? Theme.of(context).colorScheme.onPrimaryContainer 
                                              : Theme.of(context).colorScheme.onSurfaceVariant).withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.image),
                  onPressed: _sendImage,
                ),
                IconButton(
                  icon: const Icon(Icons.attach_file),
                  onPressed: _sendFile,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    onChanged: _onTyping,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.send),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

class MatrixImageWidget extends StatelessWidget {
  final Event event;
  final Client client;
  final double? width;
  final double? height;

  const MatrixImageWidget({
    super.key,
    required this.event,
    required this.client,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MatrixFile>(
      future: event.downloadAndDecryptAttachment(getThumbnail: true),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(
            snapshot.data!.bytes,
            width: width,
            height: height,
            fit: BoxFit.cover,
          );
        }
        if (snapshot.hasError) {
          return const Icon(Icons.broken_image);
        }
        return SizedBox(
          width: width,
          height: height,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      },
    );
  }
}
