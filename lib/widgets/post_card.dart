import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PostCard extends StatefulWidget {
  final String postId;
  final String username;
  final String avatarUrl;
  final String content;
  final String? imageUrl;
  final String timeAgo;
  final int likeCount;
  final int commentCount;
  final int repostCount;

  const PostCard({
    super.key,
    required this.postId,
    required this.username,
    required this.avatarUrl,
    required this.content,
    this.imageUrl,
    required this.timeAgo,
    required this.likeCount,
    required this.commentCount,
    required this.repostCount,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  bool isLiked = false;
  bool isReposted = false;
  bool _likeLoading = false;
  bool _repostLoading = false;

  @override
  void initState() {
    super.initState();
    _checkIfLiked();
    _checkIfReposted();
  }

  Future<void> _checkIfLiked() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final doc = await _firestore
        .collection('threads')
        .doc(widget.postId)
        .collection('likes')
        .doc(uid)
        .get();
    if (mounted) setState(() => isLiked = doc.exists);
  }

  Future<void> _checkIfReposted() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final doc = await _firestore
        .collection('threads')
        .doc(widget.postId)
        .collection('reposts')
        .doc(uid)
        .get();
    if (mounted) setState(() => isReposted = doc.exists);
  }

  Future<void> _toggleLike() async {
    if (_likeLoading) return; //bawal mag like habang nagloloading
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;// dapat naka login yung user

    final uid = currentUser.uid;
    setState(() {
      _likeLoading = true;
      isLiked = !isLiked; // Optimistic update
    });

    try {
      final likeRef = _firestore
          .collection('threads')
          .doc(widget.postId)
          .collection('likes')
          .doc(uid);

      final notifId = 'like_${widget.postId}_$uid';

      if (!isLiked) {
        // ── UNLIKE ──────────────────────────────────────────────
        await likeRef.delete();
        await _firestore
            .collection('threads')
            .doc(widget.postId)
            .update({'likeCount': FieldValue.increment(-1)});

        // Tanggalin ang notification
        final postDoc = await _firestore
            .collection('threads')
            .doc(widget.postId)
            .get();
        final postOwnerId = postDoc.data()?['userId'] as String?;
        if (postOwnerId != null) {
          await _firestore
              .collection('notifications')
              .doc(postOwnerId)
              .collection('userNotifications')
              .doc(notifId)
              .delete();
        }
      } else {
        // ── LIKE ────────────────────────────────────────────────
        await likeRef.set({'likedAt': FieldValue.serverTimestamp()});
        await _firestore
            .collection('threads')
            .doc(widget.postId)
            .update({'likeCount': FieldValue.increment(1)});

        // Notification — hindi sa sariling post
        final postDoc = await _firestore
            .collection('threads')
            .doc(widget.postId)
            .get();
        final postOwnerId = postDoc.data()?['userId'] as String?;

        if (postOwnerId != null && postOwnerId != uid) {
          final likerUsername = currentUser.displayName?.isNotEmpty == true
              ? currentUser.displayName!
              : currentUser.email?.split('@')[0] ?? 'Someone';

          await _firestore
              .collection('notifications')
              .doc(postOwnerId)
              .collection('userNotifications')
              .doc(notifId)
              .set({
            'type': 'like',
            'likerUid': uid,
            'likerUsername': likerUsername,
            'likerAvatarUrl': currentUser.photoURL ?? '',
            'postId': widget.postId,
            'postContent': widget.content,
            'postImageUrl': widget.imageUrl,
            'createdAt': FieldValue.serverTimestamp(),
            'isRead': false,
          });
        }
      }
    } catch (e) {
      // I-revert ang optimistic update kapag nag-error
      if (mounted) setState(() => isLiked = !isLiked);
      debugPrint('Like error: $e');
    } finally {
      if (mounted) setState(() => _likeLoading = false);
    }
  }
//  REPOST USER
  Future<void> _toggleRepost() async {
    if (_repostLoading) return;
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final uid = currentUser.uid;
    setState(() {
      _repostLoading = true;
      isReposted = !isReposted; // Optimistic update
    });

    try {
      final repostRef = _firestore
          .collection('threads')
          .doc(widget.postId)
          .collection('reposts')
          .doc(uid);

      if (!isReposted) {
        await repostRef.delete();
        await _firestore
            .collection('threads')
            .doc(widget.postId)
            .update({'repostCount': FieldValue.increment(-1)});
      } else {
        await repostRef.set({'repostedAt': FieldValue.serverTimestamp()});
        await _firestore
            .collection('threads')
            .doc(widget.postId)
            .update({'repostCount': FieldValue.increment(1)});
      }
    } catch (e) {
      if (mounted) setState(() => isReposted = !isReposted);
      debugPrint('Repost error: $e');
    } finally {
      if (mounted) setState(() => _repostLoading = false);
    }
  }

  // ─── Comment Sheet ──────────────────────────────────────────────────────────

  void _showCommentSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      // ✅ Separate StatefulWidget para hindi masara ang sheet pagkatapos mag-send
      builder: (context) => _CommentSheet(
        postId: widget.postId,
        postContent: widget.content,
        postImageUrl: widget.imageUrl,
      ),
    );
  }

  // ─── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF2A2A2A))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundImage: widget.avatarUrl.isNotEmpty
                ? NetworkImage(widget.avatarUrl)
                : null,
            backgroundColor: const Color(0xFF2A2A2A),
            child: widget.avatarUrl.isEmpty
                ? const Icon(Icons.person, color: Colors.grey, size: 18)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Header ───────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.username,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                    Text(
                      widget.timeAgo,
                      style:
                      const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // ─── Content ──────────────────────────────────────────────
                if (widget.content.isNotEmpty)
                  Text(
                    widget.content,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),

                // ─── Image ────────────────────────────────────────────────
                if (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        widget.imageUrl!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),

                const SizedBox(height: 10),

                // ─── Action Buttons (real-time counts) ────────────────────
                StreamBuilder<DocumentSnapshot>(
                  stream: _firestore
                      .collection('threads')
                      .doc(widget.postId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    final data =
                    snapshot.data?.data() as Map<String, dynamic>?;

                    // ✅ Safe cast — Firestore returns num, hindi laging int
                    final liveLikeCount =
                    (data?['likeCount'] as num? ?? widget.likeCount)
                        .toInt();
                    final liveCommentCount =
                    (data?['commentCount'] as num? ?? widget.commentCount)
                        .toInt();
                    final liveRepostCount =
                    (data?['repostCount'] as num? ?? widget.repostCount)
                        .toInt();

                    return Row(
                      children: [
                        // ── Like ────────────────────────────────────────
                        GestureDetector(
                          onTap: _toggleLike,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Row(
                              key: ValueKey(isLiked),
                              children: [
                                Icon(
                                  isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color:
                                  isLiked ? Colors.red : Colors.grey,
                                  size: 20,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$liveLikeCount',
                                  style: TextStyle(
                                    color: isLiked
                                        ? Colors.red
                                        : Colors.grey,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),

                        // ── Comment ─────────────────────────────────────
                        GestureDetector(
                          onTap: () => _showCommentSheet(context),
                          child: Row(
                            children: [
                              const Icon(Icons.chat_bubble_outline,
                                  color: Colors.grey, size: 20),
                              const SizedBox(width: 4),
                              Text(
                                '$liveCommentCount',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),

                        // ── Repost ──────────────────────────────────────
                        GestureDetector(
                          onTap: _toggleRepost,
                          child: Row(
                            children: [
                              Icon(
                                Icons.repeat,
                                color: isReposted
                                    ? Colors.green
                                    : Colors.grey,
                                size: 20,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$liveRepostCount',
                                style: TextStyle(
                                  color: isReposted
                                      ? Colors.green
                                      : Colors.grey,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Comment Sheet (Separate StatefulWidget) ───────────────────────────────────
// ✅ Kaya to separate — para hindi masara ang bottom sheet
// kapag nag-setState (e.g. pagkatapos mag-send ng comment)

class _CommentSheet extends StatefulWidget {
  final String postId;
  final String postContent;
  final String? postImageUrl;

  const _CommentSheet({
    required this.postId,
    required this.postContent,
    this.postImageUrl,
  });

  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<_CommentSheet> {
  final _commentController = TextEditingController();
  final _scrollController = ScrollController();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  bool _isSending = false;

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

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
// COMMENT USER
  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSending) return; //bawal blank

    final currentUser = _auth.currentUser;
    if (currentUser == null) return; //dapat nakalogin

    setState(() => _isSending = true);

    try {
      final username = currentUser.displayName?.isNotEmpty == true
          ? currentUser.displayName!
          : currentUser.email?.split('@')[0] ?? 'anonymous';

      // ✅ Isave ang comment
      await _firestore
          .collection('threads')
          .doc(widget.postId)
          .collection('comments')
          .add({
        'comment': text,
        'username': username,
        'avatarUrl': currentUser.photoURL ?? '',
        'userId': currentUser.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // ✅ I-increment ang commentCount
      await _firestore
          .collection('threads')
          .doc(widget.postId)
          .update({'commentCount': FieldValue.increment(1)});

      // ✅ Mag-send ng notification sa post owner
      final postDoc = await _firestore
          .collection('threads')
          .doc(widget.postId)
          .get();
      final postOwnerId = postDoc.data()?['userId'] as String?;

      if (postOwnerId != null && postOwnerId != currentUser.uid) {
        final notifId =
            'comment_${widget.postId}_${currentUser.uid}_${DateTime.now().millisecondsSinceEpoch}';
        await _firestore
            .collection('notifications')
            .doc(postOwnerId)
            .collection('userNotifications')
            .doc(notifId)
            .set({
          'type': 'comment',
          'likerUid': currentUser.uid,
          'likerUsername': username,
          'likerAvatarUrl': currentUser.photoURL ?? '',
          'postId': widget.postId,
          'postContent': widget.postContent,
          'postImageUrl': widget.postImageUrl,
          'commentText': text,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      }

      // ✅ I-clear ang input at i-scroll pababa — hindi nagsasara ang sheet
      _commentController.clear();
      await Future.delayed(const Duration(milliseconds: 300));
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to send: $e'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ─── Handle bar ──────────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade700,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Comments',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            ),
          ),
          Divider(color: Colors.grey.shade800, height: 1),

          // ─── Comments list (real-time) ────────────────────────────────
          SizedBox(
            height: 320,
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('threads')
                  .doc(widget.postId)
                  .collection('comments')
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child:
                    CircularProgressIndicator(color: Colors.white),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            color: Colors.grey, size: 40),
                        SizedBox(height: 8),
                        Text('No comments yet. Be the first!',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                final comments = snapshot.data!.docs;

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final d =
                    comments[index].data() as Map<String, dynamic>;
                    final avatarUrl = d['avatarUrl'] as String? ?? '';
                    final timeAgo = _getTimeAgo(d['createdAt']);

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Avatar
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: Colors.grey.shade800,
                            backgroundImage: avatarUrl.isNotEmpty
                                ? NetworkImage(avatarUrl)
                                : null,
                            child: avatarUrl.isEmpty
                                ? const Icon(Icons.person,
                                color: Colors.white, size: 16)
                                : null,
                          ),
                          const SizedBox(width: 10),
                          // Comment content
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      d['username'] ?? 'anonymous',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      timeAgo,
                                      style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 11),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  d['comment'] ?? '',
                                  style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          Divider(color: Colors.grey.shade800, height: 1),

          // ─── Comment input ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.grey.shade800,
                  backgroundImage:
                  (currentUser?.photoURL ?? '').isNotEmpty
                      ? NetworkImage(currentUser!.photoURL!)
                      : null,
                  child: (currentUser?.photoURL ?? '').isEmpty
                      ? const Icon(Icons.person,
                      color: Colors.white, size: 16)
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Write a comment...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: Colors.grey.shade900,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                    onSubmitted: (_) => _sendComment(),
                  ),
                ),
                const SizedBox(width: 8),
                // Send button
                GestureDetector(
                  onTap: _sendComment,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _isSending
                          ? Colors.grey.shade700
                          : Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: _isSending
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.black),
                    )
                        : const Icon(Icons.send,
                        color: Colors.black, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}