import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'create_thread_screen.dart';
import 'activity_screen.dart';
import 'search_screen.dart';
import 'profile_screen.dart';

// RootScreen - main container ng app after mag-login
// Nag-ha-handle ng bottom navigation at nagpapakita ng tamang screen
// StatefulWidget dahil nagbabago ang _currentIndex kapag nag-navigate
class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _currentIndex = 0; // Tracks kung aling screen ang currently visible

  // List ng lahat ng screens - indexed para sa bottom nav
  // Index 0: Home, 1: Search, 2: Create (placeholder), 3: Activity, 4: Profile
  final List<Widget> _screens = [
    const HomeScreen(),
    const SearchScreen(),
    const SizedBox(),     // Placeholder lang - CreateThreadScreen ay bubukas as separate route
    ActivityScreen(),
    const ProfileScreen(),
  ];

  // _onTabTapped - nag-ha-handle ng bottom nav taps
  // Index 2 (Create) ay special case - nagbubukas ng CreateThreadScreen
  // as a separate route (Navigator.push) hindi bilang tab
  void _onTabTapped(int index) {
    if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const CreateThreadScreen()),
      );
      return;
    }
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      // Ipinapakita ang screen base sa _currentIndex
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.black,
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.08),
              blurRadius: 20,
              spreadRadius: 1,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavIcon(Icons.home_outlined, Icons.home, 0),
            _buildNavIcon(Icons.search_outlined, Icons.search, 1),
            _buildCreateButton(),   // Special button para sa CreateThreadScreen
            _buildNavIconWithBadge(Icons.favorite_border, Icons.favorite, 3),
            _buildNavIcon(Icons.person_outline, Icons.person, 4),
          ],
        ),
      ),
    );
  }

  // _buildNavIcon - reusable nav icon na nagbabago ng filled/outlined
  // at background color depende kung active ang tab
  // AnimatedContainer - smooth transition kapag nagpalit ng tab
  Widget _buildNavIcon(IconData outlinedIcon, IconData filledIcon, int index) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onTabTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isActive ? Colors.grey.shade800 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          isActive ? filledIcon : outlinedIcon,
          color: isActive ? Colors.white : Colors.grey,
          size: 28,
        ),
      ),
    );
  }

  // _buildCreateButton - dedicated "+" button para sa CreateThreadScreen
  // Hindi gumagamit ng _buildNavIcon dahil palaging active ang styling nito
  Widget _buildCreateButton() {
    return GestureDetector(
      onTap: () => _onTabTapped(2),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.grey.shade800,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 26),
      ),
    );
  }

  // _buildNavIconWithBadge - katulad ng _buildNavIcon pero may red dot indicator
  // Ginagamit sa Activity tab para ipakita na may bagong notification
  Widget _buildNavIconWithBadge(
      IconData outlinedIcon, IconData filledIcon, int index) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onTabTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isActive ? Colors.grey.shade800 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              isActive ? filledIcon : outlinedIcon,
              color: isActive ? Colors.white : Colors.grey,
              size: 28,
            ),
            // Red dot badge - nakaposisyon sa upper right ng icon
            // Sa production, dapat ito ay naka-conditionally render
            // base sa kung may unread notifications
            Positioned(
              top: -2,
              right: -4,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}