import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// CreateThreadScreen - screen para sa paglikha ng bagong post/thread
// StatefulWidget dahil may mga state na nagbabago:
// _isPosting, _showImageInput, at text controllers
class CreateThreadScreen extends StatefulWidget {
  const CreateThreadScreen({super.key});

  @override
  State<CreateThreadScreen> createState() => _CreateThreadScreenState();
}

class _CreateThreadScreenState extends State<CreateThreadScreen> {
  // Controllers para sa text input fields
  // Ginagamit ang TextEditingController para ma-access ang value ng TextField
  final TextEditingController _threadController = TextEditingController();
  final TextEditingController _imageUrlController = TextEditingController();

  // FocusNode - para ma-control kung kailan focused ang TextField
  final FocusNode _focusNode = FocusNode();

  bool _isPosting = false;      // Pinipigilan ang double-submit habang nag-uupload
  bool _showImageInput = false; // Toggle para ipakita/itago ang image URL field

  // _postThread - main function na nagse-save ng thread sa Firestore
  // Ginagamit ang 'threads' collection, pareho sa kinukuha ng HomeScreen
  // at SearchScreen gamit ang StreamBuilder
  Future<void> _postThread() async {
    // Guard clause - hindi mag-post kung walang content at walang image
    if (_threadController.text.isEmpty && _imageUrlController.text.isEmpty) return;

    setState(() => _isPosting = true);

    try {
      // Kinukuha ang currently logged-in user mula sa Firebase Auth
      // Pareho ang pattern sa ProfileScreen para sa user info
      final user = FirebaseAuth.instance.currentUser;

      // Nagse-save ng bagong document sa 'threads' Firestore collection
      // Ang mga field na ito ay kinukuha ng HomeScreen at SearchScreen
      // sa pamamagitan ng PostCard widget (username, avatarUrl, content, imageUrl)
      await FirebaseFirestore.instance.collection('threads').add({
        'content': _threadController.text.trim(),
        'username': user?.email ?? 'anonymous', // Fallback kung walang logged-in user
        'userId': user?.uid,
        'createdAt': FieldValue.serverTimestamp(), // Server timestamp para sa consistent ordering
        'likes': 0,
        'replies': 0,
        'imageUrl': _imageUrlController.text.trim().isEmpty
            ? null  // Null kung walang image, para hindi mag-render ng broken image sa PostCard
            : _imageUrlController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Thread Posted!")),
        );
        // Isinasara ang screen at bumabalik sa HomeScreen (RootScreen)
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      // Laging ire-reset ang _isPosting kahit may error o success
      setState(() => _isPosting = false);
    }
  }

  @override
  void dispose() {
    // Kailangan i-dispose ang controllers at focusNode para maiwasan ang memory leaks
    // Laging ginagawa ito sa StatefulWidget kapag may controllers
    _threadController.dispose();
    _imageUrlController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        // Cancel button - gumagamit ng Navigator.pop para bumalik sa RootScreen
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            "Cancel",
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
        leadingWidth: 80,
        title: const Text(
          "New thread",
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Expanded + SingleChildScrollView - para ma-scroll ang content
          // kapag lumabas ang keyboard at maging maliit ang available space
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Placeholder avatar - sa production, kukuha ng
                      // actual avatar ng logged-in user mula sa Firestore
                      const CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.grey,
                        child: Icon(Icons.person, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  "cheifuu", // Sa production, dapat dynamic mula sa Firebase Auth
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: () {},
                                  child: const Text(
                                    "Add a topic",
                                    style: TextStyle(color: Colors.grey, fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Main text input para sa thread content
                            // maxLines: null = pwedeng mag-expand ang TextField
                            // autofocus: true = agad na bumubukas ang keyboard
                            // onChanged nagte-trigger ng setState para ma-update
                            // ang Post button (enabled/disabled state)
                            TextField(
                              controller: _threadController,
                              focusNode: _focusNode,
                              maxLines: null,
                              autofocus: true,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                hintText: "What's new?",
                                hintStyle: TextStyle(color: Colors.grey),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (value) => setState(() {}),
                            ),
                            const SizedBox(height: 12),

                            // Image URL input - visible lang kapag _showImageInput = true
                            // Nag-ti-trigger ng setState sa onChanged para
                            // mag-render agad ang live preview sa ibaba
                            if (_showImageInput) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _imageUrlController,
                                      style: const TextStyle(color: Colors.white, fontSize: 14),
                                      decoration: InputDecoration(
                                        hintText: 'Paste image URL...',
                                        hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                                        filled: true,
                                        fillColor: Colors.grey.shade900,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide.none,
                                        ),
                                        isDense: true,
                                        contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 10),
                                      ),
                                      onChanged: (value) => setState(() {}),
                                    ),
                                  ),
                                  // X button para itago ang image input at i-clear ang URL
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        _showImageInput = false;
                                        _imageUrlController.clear();
                                      });
                                    },
                                    icon: const Icon(Icons.close, color: Colors.grey, size: 18),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Live image preview - nagre-render kapag may URL
                              // errorBuilder handles broken/invalid URLs
                              // Ang imageUrl na ito ay ang same field na ginagamit
                              // ng PostCard sa HomeScreen para ipakita ang image ng post
                              if (_imageUrlController.text.isNotEmpty)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    _imageUrlController.text.trim(),
                                    width: double.infinity,
                                    height: 200,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade900,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          'Invalid image URL',
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 12),
                            ],

                            // Icon buttons sa toolbar
                            // Image icon - nag-to-toggle ng _showImageInput
                            // Nagiging white kapag active, grey kapag hindi
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => setState(() => _showImageInput = !_showImageInput),
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 16),
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: _showImageInput ? Colors.white : Colors.grey,
                                      size: 24,
                                    ),
                                  ),
                                ),
                                _buildIconButton(Icons.gif_box_outlined),
                                _buildIconButton(Icons.emoji_emotions_outlined),
                                _buildIconButton(Icons.format_list_bulleted),
                                _buildIconButton(Icons.note_outlined),
                                _buildIconButton(Icons.location_on_outlined),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: Colors.grey.shade800,
                        child: const Icon(Icons.person, color: Colors.grey, size: 16),
                      ),
                      const SizedBox(width: 12),
                      const Text("Add to thread", style: TextStyle(color: Colors.grey, fontSize: 14)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Bottom bar - nakalagay sa labas ng Expanded para laging visible
          // kahit naka-scroll ang content
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade800, width: 0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.public, color: Colors.grey.shade600, size: 18),
                    const SizedBox(width: 8),
                    Text("Reply options",
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                  ],
                ),

                // Post button - disabled kapag walang content at walang image,
                // at kapag nag-po-post pa (_isPosting = true)
                // Nagpapakita ng loading spinner habang nag-uupload sa Firestore
                ElevatedButton(
                  onPressed: (_threadController.text.isNotEmpty ||
                      _imageUrlController.text.isNotEmpty) && !_isPosting
                      ? _postThread
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor: Colors.grey.shade800,
                    disabledForegroundColor: Colors.grey,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  ),
                  child: _isPosting
                      ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                  )
                      : const Text("Post", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper method para sa mga icon buttons sa toolbar
  // Reusable para hindi paulit-ulit ang code (DRY principle)
  Widget _buildIconButton(IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: GestureDetector(
        onTap: () {},
        child: Icon(icon, color: Colors.grey, size: 24),
      ),
    );
  }
}