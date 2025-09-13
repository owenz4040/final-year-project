// Import necessary Flutter packages and custom screens
import 'package:flutter/material.dart';
import 'users_screen.dart';
import 'logs_screen.dart';

/// Main admin dashboard screen that provides navigation between different sections
/// Features a modern sidebar navigation with Users Management and System Logs
class AdminScreen extends StatefulWidget {
  const AdminScreen({Key? key}) : super(key: key);

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

/// State class for AdminScreen managing navigation and screen switching
class _AdminScreenState extends State<AdminScreen> {
  // Track which navigation item is currently selected (0 = Users, 1 = Logs)
  int _selectedIndex = 0;

  // List of screens corresponding to navigation items
  final List<Widget> _screens = [
    const UsersScreen(),    // User management interface
    const LogsScreen(),     // System logs and analytics
  ];

  // Navigation item configuration with icons, titles, and descriptions
  final List<NavigationItem> _navigationItems = [
    NavigationItem(
      icon: Icons.people_rounded,              // Users icon
      title: 'Users Management',               // Primary title
      subtitle: 'Manage user accounts and permissions', // Description
      index: 0,                               // Navigation index
    ),
    NavigationItem(
      icon: Icons.analytics_rounded,           // Analytics icon
      title: 'System Logs',                   // Primary title
      subtitle: 'View and analyze system activity', // Description
      index: 1,                               // Navigation index
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Light app background
      body: Row(
        children: [
          // Ultra-Modern Sidebar Navigation with Gradient Background
          // Fixed width sidebar containing navigation and admin profile
          Container(
            width: 320,                        // Fixed sidebar width
            decoration: BoxDecoration(
              // Subtle gradient from white to light gray
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white,                // Pure white at top-left
                  const Color(0xFFF8FAFC),    // Light gray at bottom-right
                ],
              ),
              // Subtle shadow for depth and separation from main content
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E293B).withOpacity(0.08), // Dark shadow with transparency
                  blurRadius: 32,                   // Soft, wide shadow
                  offset: const Offset(4, 0),      // Slight horizontal offset
                ),
              ],
              // Right border to separate sidebar from main content
              border: Border(
                right: BorderSide(
                  color: const Color(0xFFE2E8F0).withOpacity(0.6), // Semi-transparent border
                  width: 1,                        // Thin border line
                ),
              ),
            ),
            child: Column(
              children: [
                // Stunning Header with Gradient Background and Admin Profile
                Container(
                  padding: const EdgeInsets.all(32), // Generous padding around header content
                  decoration: BoxDecoration(
                    // Blue to purple gradient for visual appeal
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF667EEA),   // Primary blue
                        const Color(0xFF764BA2),   // Secondary purple
                      ],
                    ),
                    // Rounded bottom corners for modern appearance
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                    // Colored shadow matching the gradient
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF667EEA).withOpacity(0.3), // Blue shadow
                        blurRadius: 24,            // Soft shadow
                        offset: const Offset(0, 8), // Downward shadow
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Elegant Avatar with Glow Effect for Admin Profile
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          // White glow effect around avatar
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withOpacity(0.3), // Semi-transparent white
                              blurRadius: 16,          // Soft glow radius
                              spreadRadius: 4,         // Glow spread
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 42,                  // Outer avatar size
                          backgroundColor: Colors.white, // White border
                          child: CircleAvatar(
                            radius: 38,                // Inner avatar size
                            backgroundImage: AssetImage('admin.jpg'), // Admin profile image
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),    // Spacing between avatar and content
                      // Modern Header Content with Glass-morphism Effect
                      Container(
                        padding: const EdgeInsets.all(20), // Internal padding
                        decoration: BoxDecoration(
                          // Semi-transparent white overlay for glass effect
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20), // Rounded container
                          // Semi-transparent border for glass morphism
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.admin_panel_settings_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Admin Dashboard',
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Looker Moderator Pro',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Colors.white.withOpacity(0.8),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Enhanced Navigation Items with Modern Spacing
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 8), // Reduced bottom padding
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 16),
                          child: Text(
                            'NAVIGATION',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        Expanded( // Wrap navigation items in Expanded
                          child: ListView(
                            children: _navigationItems.map((item) => _buildNavItem(item)).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Compact Footer with Version Info
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 16), // Reduced margins
                  padding: const EdgeInsets.all(12), // Reduced padding from 20 to 12
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC), // Single color instead of gradient
                    borderRadius: BorderRadius.circular(12), // Reduced radius
                    border: Border.all(
                      color: const Color(0xFFE2E8F0).withOpacity(0.6),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6), // Reduced padding
                        decoration: BoxDecoration(
                          color: const Color(0xFF43E97B).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6), // Reduced radius
                        ),
                        child: Icon(
                          Icons.circle,
                          size: 8, // Much smaller icon
                          color: const Color(0xFF43E97B),
                        ),
                      ),
                      const SizedBox(width: 8), // Reduced spacing
                      Text(
                        'v1.0.0 • Online',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                          fontSize: 11, // Smaller font
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Premium Main Content Area with Subtle Background Gradient
          // This expandable area displays the selected screen content
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                // Subtle vertical gradient for visual depth
                gradient: LinearGradient(
                  begin: Alignment.topCenter,    // Start from top
                  end: Alignment.bottomCenter,   // End at bottom
                  colors: [
                    const Color(0xFFFBFBFB),     // Lighter at top
                    const Color(0xFFF8FAFC),     // Slightly darker at bottom
                  ],
                ),
              ),
              // Display the currently selected screen based on navigation index
              child: _screens[_selectedIndex],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds individual navigation items with modern styling and animations
  /// Handles selection state, hover effects, and visual feedback
  Widget _buildNavItem(NavigationItem item) {
    // Check if this navigation item is currently selected
    final isSelected = _selectedIndex == item.index;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12), // Spacing between navigation items
      child: Material(
        color: Colors.transparent,              // Transparent background for InkWell
        child: InkWell(
          borderRadius: BorderRadius.circular(20), // Rounded ripple effect
          onTap: () {
            // Update selected index when navigation item is tapped
            setState(() {
              _selectedIndex = item.index;
            });
          },
          child: AnimatedContainer(
            // Smooth animation for state changes (300ms duration)
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,            // Smooth easing curve
            padding: const EdgeInsets.all(20),  // Internal padding
            decoration: BoxDecoration(
              // Conditional gradient background for selected state
              gradient: isSelected 
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF667EEA).withOpacity(0.1), // Light blue
                      const Color(0xFF764BA2).withOpacity(0.05), // Light purple
                    ],
                  )
                : null,                         // No gradient when not selected
              borderRadius: BorderRadius.circular(20), // Rounded corners
              // Conditional border styling based on selection state
              border: isSelected 
                ? Border.all(
                    color: const Color(0xFF667EEA).withOpacity(0.3), // Blue border
                    width: 2,
                  )
                : Border.all(
                    color: Colors.transparent,  // Invisible border
                    width: 2,
                  ),
              // Conditional shadow for selected items
              boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF667EEA).withOpacity(0.15), // Blue shadow
                      blurRadius: 16,          // Soft blur
                      offset: const Offset(0, 4), // Slight downward offset
                    ),
                  ]
                : null,                        // No shadow when not selected
            ),
            child: Row(
              children: [
                // Icon container with conditional styling based on selection
                Container(
                  padding: const EdgeInsets.all(12), // Icon padding
                  decoration: BoxDecoration(
                    // Gradient background for icon - changes based on selection
                    gradient: isSelected 
                      ? LinearGradient(
                          colors: [
                            const Color(0xFF667EEA), // Primary blue
                            const Color(0xFF764BA2), // Secondary purple
                          ],
                        )
                      : LinearGradient(
                          colors: [
                            const Color(0xFF64748B).withOpacity(0.1), // Light gray
                            const Color(0xFF94A3B8).withOpacity(0.05), // Lighter gray
                          ],
                        ),
                    borderRadius: BorderRadius.circular(14), // Rounded icon container
                    // Shadow for selected icon containers
                    boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF667EEA).withOpacity(0.3), // Blue shadow
                            blurRadius: 8,        // Soft shadow
                            offset: const Offset(0, 2), // Slight downward offset
                          ),
                        ]
                      : null,                  // No shadow for unselected
                  ),
                  child: Icon(
                    item.icon,                 // Display the navigation icon
                    size: 22,                  // Icon size
                    color: isSelected 
                      ? Colors.white           // White icon when selected
                      : const Color(0xFF64748B), // Gray icon when not selected
                  ),
                ),
                const SizedBox(width: 20),     // Spacing between icon and text
                // Text content area that expands to fill available space
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, // Left-align text
                    children: [
                      // Primary title text with conditional styling
                      Text(
                        item.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: isSelected 
                            ? const Color(0xFF1E293B) // Dark text when selected
                            : const Color(0xFF475569), // Medium gray when not selected
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600, // Bolder when selected
                          letterSpacing: 0.3,    // Slight letter spacing
                        ),
                      ),
                      const SizedBox(height: 4), // Small spacing between title and subtitle
                      // Subtitle text with conditional styling
                      Text(
                        item.subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isSelected 
                            ? const Color(0xFF64748B) // Medium gray when selected
                            : const Color(0xFF94A3B8), // Light gray when not selected
                          fontWeight: FontWeight.w500, // Medium font weight
                        ),
                      ),
                    ],
                  ),
                ),
                // Chevron indicator for selected items only
                if (isSelected)
                  Container(
                    padding: const EdgeInsets.all(6), // Small padding around chevron
                    decoration: BoxDecoration(
                      color: const Color(0xFF667EEA).withOpacity(0.1), // Light blue background
                      borderRadius: BorderRadius.circular(8), // Rounded chevron container
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded, // Right arrow icon
                      color: const Color(0xFF667EEA), // Primary blue color
                      size: 18,                    // Small icon size
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Data model class for navigation items in the admin sidebar
/// Contains all necessary information for displaying and handling navigation
class NavigationItem {
  final IconData icon;        // Icon to display for this navigation item
  final String title;         // Primary title text (e.g., "Users Management")
  final String subtitle;      // Descriptive subtitle text (e.g., "Manage user accounts...")
  final int index;           // Index for navigation tracking (0, 1, 2, etc.)

  /// Constructor requiring all navigation item properties
  NavigationItem({
    required this.icon,       // Must provide an icon
    required this.title,      // Must provide a title
    required this.subtitle,   // Must provide a subtitle
    required this.index,      // Must provide an index
  });
} 