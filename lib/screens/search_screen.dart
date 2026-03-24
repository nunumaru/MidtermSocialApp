import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/post_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _isSearching = false;
  String _query = '';

  final List<String> _recentSearches = [
    'flutter dev',
    'taylor swift',
    'cheifuu',
    'photography',
  ];

  final List<Map<String, String>> _suggestedUsers = [
    {
      'username': 'flutter.dev',
      'handle': '@flutterdev',
      'avatar': 'https://i.pravatar.cc/150?img=10',
      'bio': 'Official Flutter team account.',
    },
    {
      'username': 'dart_lang',
      'handle': '@dartlang',
      'avatar': 'https://i.pravatar.cc/150?img=20',
      'bio': 'The Dart programming language.',
    },
    {
      'username': 'jane.doe',
      'handle': '@janedoe',
      'avatar': 'https://i.pravatar.cc/150?img=5',
      'bio': 'UI/UX designer & Flutter enthusiast.',
    },
    {
      'username': 'devwithkai',
      'handle': '@devwithkai',
      'avatar': 'https://i.pravatar.cc/150?img=12',
      'bio': 'Building cool stuff with code ✨',
    },
    {
      'username': 'pixel.art.ph',
      'handle': '@pixelartph',
      'avatar': 'https://i.pravatar.cc/150?img=33',
      'bio': 'Digital artist from the Philippines 🇵🇭',
    },
  ];

  late TabController _tabController;
  final Set<String> _following = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _focusNode.addListener(() {
      setState(() {
        _isSearching = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _query = value.trim().toLowerCase();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
    });
    _focusNode.unfocus();
  }

  void _submitRecentSearch(String term) {
    _searchController.text = term;
    setState(() {
      _query = term.toLowerCase();
      _isSearching = true;
    });
    _focusNode.requestFocus();
  }

  void _removeRecentSearch(String term) {
    setState(() {
      _recentSearches.remove(term);
    });
  }

  List<Map<String, String>> get _filteredUsers {
    if (_query.isEmpty) return _suggestedUsers;
    return _suggestedUsers.where((user) {
      return user['username']!.toLowerCase().contains(_query) ||
          user['handle']!.toLowerCase().contains(_query) ||
          user['bio']!.toLowerCase().contains(_query);
    }).toList();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: _buildSearchBar(),
        titleSpacing: 16,
        bottom: _query.isNotEmpty
            ? TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'People'),
            Tab(text: 'Posts'),
          ],
        )
            : null,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildSearchBar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 44,
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Icon(Icons.search, color: Colors.grey, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _focusNode,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'Search FΛMΣ',
                hintStyle: TextStyle(color: Colors.grey, fontSize: 15),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
            ),
          ),
          if (_query.isNotEmpty)
            GestureDetector(
              onTap: _clearSearch,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: Colors.grey,
                    shape: BoxShape.circle,
                  ),
                  child:
                  const Icon(Icons.close, color: Colors.black, size: 12),
                ),
              ),
            ),
          if (_query.isEmpty) const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_query.isNotEmpty) {
      return TabBarView(
        controller: _tabController,
        children: [
          _buildPeopleResults(),
          _buildPostResults(),
        ],
      );
    }
    return _buildDiscoveryView();
  }

  // ─── Discovery view ───────────────────────────────────────────────────────

  Widget _buildDiscoveryView() {
    return ListView(
      children: [
        if (_recentSearches.isNotEmpty) ...[
          _buildSectionHeader('Recent', showClear: true),
          ..._recentSearches.map((term) => _buildRecentSearchTile(term)),
          const SizedBox(height: 8),
        ],
        _buildSectionHeader('Suggested for you'),
        ..._suggestedUsers
            .map((user) => _buildUserTile(user, showFollowBtn: true)),
        const SizedBox(height: 24),
        _buildSectionHeader('Trending topics'),
        _buildTrendingChips(),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildSectionHeader(String title, {bool showClear = false}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          if (showClear)
            GestureDetector(
              onTap: () => setState(() => _recentSearches.clear()),
              child: const Text(
                'Clear all',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentSearchTile(String term) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.history, color: Colors.grey, size: 20),
      ),
      title: Text(term, style: const TextStyle(color: Colors.white)),
      trailing: GestureDetector(
        onTap: () => _removeRecentSearch(term),
        child: const Icon(Icons.close, color: Colors.grey, size: 18),
      ),
      onTap: () => _submitRecentSearch(term),
    );
  }

  Widget _buildTrendingChips() {
    final trends = [
      '#Flutter',
      '#DartLang',
      '#Firebase',
      '#UIDesign',
      '#OpenSource',
      '#MobileApp',
      '#Philippines',
      '#TechTwitter',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: trends
            .map(
              (tag) => GestureDetector(
            onTap: () => _submitRecentSearch(tag),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade800),
              ),
              child: Text(
                tag,
                style:
                const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
        )
            .toList(),
      ),
    );
  }

  // ─── People results ───────────────────────────────────────────────────────

  Widget _buildPeopleResults() {
    final results = _filteredUsers;
    if (results.isEmpty) {
      return _buildEmptyState('No users found for "$_query"');
    }
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) =>
          _buildUserTile(results[index], showFollowBtn: true),
    );
  }

  Widget _buildUserTile(Map<String, String> user, {bool showFollowBtn = false}) {
    return ListTile(
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: CircleAvatar(
        radius: 24,
        backgroundImage: NetworkImage(user['avatar']!),
      ),
      title: Text(
        user['username']!,
        style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(user['handle']!,
              style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 2),
          Text(user['bio']!,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
      isThreeLine: true,
      trailing: showFollowBtn ? _buildFollowButton(user['username']!) : null,
    );
  }

  Widget _buildFollowButton(String username) {
    final isFollowing = _following.contains(username);
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isFollowing) {
            _following.remove(username);
          } else {
            _following.add(username);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isFollowing ? Colors.transparent : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isFollowing ? Colors.grey.shade700 : Colors.white,
          ),
        ),
        child: Text(
          isFollowing ? 'Following' : 'Follow',
          style: TextStyle(
            color: isFollowing ? Colors.grey : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // ─── Post results (Firestore) ─────────────────────────────────────────────

  Widget _buildPostResults() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('threads')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Colors.white));
        }
        if (snapshot.hasError) {
          return _buildEmptyState('Something went wrong.');
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState('No posts yet.');
        }

        final filtered = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final content =
          (data['content'] as String? ?? '').toLowerCase();
          final username =
          (data['username'] as String? ?? '').toLowerCase();
          return content.contains(_query) || username.contains(_query);
        }).toList();

        if (filtered.isEmpty) {
          return _buildEmptyState('No posts found for "$_query"');
        }

        return ListView.builder(
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final data =
            filtered[index].data() as Map<String, dynamic>;

            // ✅ Safe na — lahat ng required fields ay naipapasa na
            return PostCard(
              username: data['username'] ?? 'anonymous',
              avatarUrl: data['avatarUrl'] ??
                  'https://www.gravatar.com/avatar/?d=mp',
              content: data['content'] ?? '',
              imageUrl: data['imageUrl'],
              postId: filtered[index].id,
              timeAgo: _getTimeAgo(data['createdAt']),
              likeCount: (data['likeCount'] as num? ?? 0).toInt(),       // ✅ FIXED
              commentCount: (data['commentCount'] as num? ?? 0).toInt(), // ✅ FIXED
              repostCount: (data['repostCount'] as num? ?? 0).toInt(),   // ✅ FIXED
            );
          },
        );
      },
    );
  }

  // ─── Empty state ──────────────────────────────────────────────────────────

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, color: Colors.grey.shade700, size: 52),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Colors.grey, fontSize: 15),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}