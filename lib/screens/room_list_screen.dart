import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import '../services/matrix_service.dart';
import 'chat_screen.dart';

class RoomListScreen extends StatefulWidget {
  const RoomListScreen({super.key});

  @override
  State<RoomListScreen> createState() => _RoomListScreenState();
}

class _RoomListScreenState extends State<RoomListScreen> {
  String _searchQuery = '';

  void _showCreateRoomDialog(BuildContext context, Client client) {
    final controller = TextEditingController();
    final userController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => DefaultTabController(
        length: 2,
        child: AlertDialog(
          title: const Text('New Chat'),
          content: SizedBox(
            height: 250,
            width: 400,
            child: Column(
              children: [
                const TabBar(
                  tabs: [Tab(text: 'Room'), Tab(text: 'Direct Message')],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: TextField(
                          controller: controller,
                          decoration: const InputDecoration(hintText: 'Room name', prefixIcon: Icon(Icons.group)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: TextField(
                          controller: userController,
                          decoration: const InputDecoration(hintText: '@user:server.com', prefixIcon: Icon(Icons.person)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (controller.text.isNotEmpty) {
                  await client.createRoom(name: controller.text);
                } else if (userController.text.isNotEmpty) {
                  await client.startDirectChat(userController.text.trim());
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPublicRooms(BuildContext context, Client client) async {
    final response = await client.getPublicRooms();
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Explore Public Rooms', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: response.chunk.length,
                itemBuilder: (context, index) {
                  final room = response.chunk[index];
                  return ListTile(
                    title: Text(room.name ?? room.canonicalAlias ?? 'Unknown Room'),
                    subtitle: Text('${room.numJoinedMembers} members'),
                    trailing: ElevatedButton(
                      onPressed: () async {
                        await client.joinRoom(room.roomId);
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Join'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUserSearch(BuildContext context, Client client) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            height: 400,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: 'Search users...',
                    suffixIcon: Icon(Icons.search),
                  ),
                  onSubmitted: (_) => setModalState(() {}),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: controller.text.isEmpty
                      ? const Center(child: Text('Enter ID to search'))
                      : FutureBuilder(
                          future: client.searchUserDirectory(controller.text),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                            final users = (snapshot.data as dynamic)?.results ?? [];
                            return ListView.builder(
                              itemCount: users.length,
                              itemBuilder: (context, index) {
                                final user = users[index];
                                return ListTile(
                                  leading: CircleAvatar(child: Text(user.displayName?[0] ?? '?')),
                                  title: Text(user.displayName ?? user.userId),
                                  subtitle: Text(user.userId),
                                  onTap: () async {
                                    await client.startDirectChat(user.userId);
                                    if (context.mounted) Navigator.pop(context);
                                  },
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matrixService = context.watch<MatrixService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rooms'),
        actions: [
          IconButton(
            icon: const Icon(Icons.explore),
            tooltip: 'Public Rooms',
            onPressed: () => _showPublicRooms(context, matrixService.client!),
          ),
          IconButton(
            icon: const Icon(Icons.person_search),
            tooltip: 'Find Users',
            onPressed: () => _showUserSearch(context, matrixService.client!),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => matrixService.logout(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search rooms...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('New Room'),
        onPressed: () => _showCreateRoomDialog(context, matrixService.client!),
      ),
      body: StreamBuilder(
        stream: matrixService.roomsStream,
        builder: (context, snapshot) {
          var rooms = List<Room>.from(matrixService.rooms);
          
          if (_searchQuery.isNotEmpty) {
            rooms = rooms.where((r) => r.getLocalizedDisplayname().toLowerCase().contains(_searchQuery)).toList();
          }

          rooms.sort((a, b) {
            final aTime = a.lastEvent?.originServerTs;
            final bTime = b.lastEvent?.originServerTs;
            if (aTime == null) return 1;
            if (bTime == null) return -1;
            return bTime.compareTo(aTime);
          });

          if (rooms.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[700]),
                  const SizedBox(height: 16),
                  const Text('No rooms yet', style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: rooms.length,
            separatorBuilder: (context, index) => const Divider(height: 1, indent: 72, color: Colors.white10),
            itemBuilder: (context, index) {
              final room = rooms[index];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: Hero(
                  tag: 'avatar_${room.id}',
                  child: room.avatar != null
                      ? AvatarWidget(
                          mxcUri: room.avatar,
                          client: matrixService.client!,
                          radius: 24,
                        )
                      : CircleAvatar(
                          radius: 24,
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                          child: Text(
                            room.getLocalizedDisplayname().isEmpty ? '?' : room.getLocalizedDisplayname()[0].toUpperCase(),
                            style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer),
                          ),
                        ),
                ),
                title: Text(
                  room.getLocalizedDisplayname(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  room.lastEvent?.content['body']?.toString() ?? 'No messages yet',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey[400]),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (room.lastEvent != null)
                      Text(
                        DateFormat('HH:mm').format(room.lastEvent!.originServerTs),
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    if (room.notificationCount > 0)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          room.notificationCount.toString(),
                          style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 11),
                        ),
                      ),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(room: room),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class AvatarWidget extends StatelessWidget {
  final Uri? mxcUri;
  final Client client;
  final double radius;

  const AvatarWidget({
    super.key,
    required this.mxcUri,
    required this.client,
    this.radius = 24,
  });

  Future<Uint8List?> _fetchAvatar() async {
    if (mxcUri == null) return null;
    final url = await mxcUri!.getThumbnailUri(client, width: radius * 2, height: radius * 2);
    final response = await http.get(url, headers: {
      'Authorization': 'Bearer ${client.accessToken}',
    });
    if (response.statusCode == 200) {
      return response.bodyBytes;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (mxcUri == null) return Icon(Icons.person, size: radius);

    return FutureBuilder<Uint8List?>(
      future: _fetchAvatar(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          return CircleAvatar(
            radius: radius,
            backgroundImage: MemoryImage(snapshot.data!),
          );
        }
        return CircleAvatar(
          radius: radius,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );
  }
}