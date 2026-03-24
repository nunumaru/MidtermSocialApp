import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text('Not logged in.', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          elevation: 0,
          title: const Text(
            'Activity',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'Likes'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _NotificationList(uid: currentUser.uid, filterType: null),
            _NotificationList(uid: currentUser.uid, filterType: 'like'),
          ],
        ),
      ),
    );
  }
}

// ─── Notification List ────────────────────────────────────────────────────────

class _NotificationList extends StatelessWidget {
  final String uid;
  final String? filterType; // null = all, 'like' = likes only

  const _NotificationList({required this.uid, this.filterType});

  @override
  Widget build(BuildContext context) {
    Query query = FirebaseFirestore.instance
        .collection('notifications')
        .doc(uid)
        .collection('userNotifications')
        .orderBy('createdAt', descending: true);

    // Filter by type kung may filterType
    if (filterType != null) {
      query = query.where('type', isEqualTo: filterType);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: Colors.grey.shade700, size: 48),
                const SizedBox(height: 12),
                const Text('Something went wrong.',
                    style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        final notifications = snapshot.data?.docs ?? [];

        if (notifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_off_outlined,
                    color: Colors.grey.shade700, size: 52),
                const SizedBox(height: 12),
                Text(
                  filterType == 'like'
                      ? 'No likes yet.'
                      : 'No activity yet.',
                  style: const TextStyle(color: Colors.grey, fontSize: 15),
                ),
              ],
            ),
          );
        }

        // Mark all as read kapag nabuksan ang screen
        _markAllAsRead(uid);

        return ListView.builder(
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final data = notifications[index].data() as Map<String, dynamic>;
            return _NotificationTile(
              data: data,
              notifId: notifications[index].id,
              uid: uid,
            );
          },
        );
      },
    );
  }

  void _markAllAsRead(String uid) {
    FirebaseFirestore.instance
        .collection('notifications')
        .doc(uid)
        .collection('userNotifications')
        .where('isRead', isEqualTo: false)
        .get()
        .then((snapshot) {
      for (final doc in snapshot.docs) {
        doc.reference.update({'isRead': true});
      }
    });
  }
}

// ─── Notification Tile ────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final Map<String, dynamic> data;
  final String notifId;
  final String uid;

  const _NotificationTile({
    required this.data,
    required this.notifId,
    required this.uid,
  });

  String _getTimeAgo(dynamic timestamp) {
    if (timestamp == null) return '';
    final now = DateTime.now();
    final createdAt = (timestamp as Timestamp).toDate();
    final diff = now.difference(createdAt);

    if (diff.inSeconds < 60) return '${diff.inSeconds}s';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  // Kunin ang icon at label depende sa notification type
  IconData _getIcon(String type) {
    switch (type) {
      case 'like':
        return Icons.favorite;
      case 'comment':
        return Icons.chat_bubble;
      case 'repost':
        return Icons.repeat;
      case 'follow':
        return Icons.person_add;
      default:
        return Icons.notifications;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'like':
        return Colors.red;
      case 'comment':
        return Colors.blue;
      case 'repost':
        return Colors.green;
      case 'follow':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getMessage(String type) {
    switch (type) {
      case 'like':
        return 'liked your post';
      case 'comment':
        return 'commented on your post';
      case 'repost':
        return 'reposted your thread';
      case 'follow':
        return 'started following you';
      default:
        return 'interacted with your post';
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = data['type'] as String? ?? 'like';
    final avatarUrl = data['likerAvatarUrl'] as String? ?? '';
    final username = data['likerUsername'] as String? ?? 'Someone';
    final timeAgo = _getTimeAgo(data['createdAt']);
    final postContent = data['postContent'] as String? ?? '';
    final postImageUrl = data['postImageUrl'] as String?;
    final isUnread = data['isRead'] == false;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        // Unread = slight highlight
        color: isUnread ? const Color(0xFF1A1A1A) : Colors.transparent,
        border: Border(bottom: BorderSide(color: Colors.grey.shade900)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Left: Avatar + Icon Badge ──────────────────────────────────
          Stack(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.grey.shade800,
                backgroundImage:
                avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                child: avatarUrl.isEmpty
                    ? const Icon(Icons.person, color: Colors.white, size: 22)
                    : null,
              ),
              // Type icon badge sa lower-right ng avatar
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: _getIconColor(type),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black, width: 1.5),
                  ),
                  child: Icon(
                    _getIcon(type),
                    color: Colors.white,
                    size: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),

          // ─── Right: Content ──────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Username + time
                Row(
                  children: [
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: username,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            const TextSpan(text: '  '),
                            TextSpan(
                              text: timeAgo,
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Unread dot indicator
                    if (isUnread)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),

                // Action message (e.g. "liked your post")
                Text(
                  _getMessage(type),
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),

                // ─── Post preview (yung ni-like na post) ─────────────────
                if ((postContent.isNotEmpty || postImageUrl != null) &&
                    type != 'follow') ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade900,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade800),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Post text preview
                        if (postContent.isNotEmpty)
                          Text(
                            postContent,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        // Post image preview
                        if (postImageUrl != null &&
                            postImageUrl.isNotEmpty) ...[
                          if (postContent.isNotEmpty)
                            const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              postImageUrl,
                              height: 120,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}