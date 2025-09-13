# Looker Moderator Admin Panel

A Flutter web application for moderators to manage users and monitor system activity in the Looker project.

## Features

### Users Management
- **View All Users**: See a list of all registered users
- **User Details**: Expandable dropdown showing user information
- **User Locations**: View the last known location of any user on a map
- **Search History**: Browse all search queries made by a user with filtering
- **Add Users**: Create new user accounts
- **Delete Users**: Remove users and all their associated data

### System Logs
- **Activity Monitoring**: View all system activity logs
- **Filtering**: Filter logs by time period and log type
- **Search**: Search through log messages and user names
- **Exclusions**: Image detection logs are automatically filtered out

## Setup Instructions

### Prerequisites
- Flutter SDK (3.0.0 or higher)
- Dart SDK
- Backend server running on localhost:8080

### Installation

1. **Navigate to the moderator directory:**
   ```bash
   cd moderator
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run the application:**
   ```bash
   flutter run -d chrome
   ```

### Backend Requirements

Make sure your backend server (looker_backend) is running and includes the following endpoints:

- `GET /admin/users` - List all users
- `DELETE /admin/user` - Delete a user
- `GET /admin/user/search_history` - Get user search history
- `GET /admin/user/last_location` - Get user's last location
- `GET /admin/user/locations` - Get all user locations
- `GET /admin/user/myplaces` - Get user's saved places
- `GET /admin/logs` - Get system logs

## Usage

### Accessing the Admin Panel
1. Open the application in your web browser
2. The admin panel will load with the Users Management tab active

### Managing Users
1. **View Users**: All users are displayed in an expandable list
2. **User Details**: Click "User Details" to see comprehensive user information
3. **Location View**: Click "Last Location" to see the user's location on a map
4. **Search History**: Click "Search History" to view and filter user searches
5. **Add User**: Click "Add User" button to create a new user account
6. **Delete User**: Click "Delete User" to remove a user and all their data

### Monitoring Logs
1. **Switch to Logs**: Click on "System Logs" in the sidebar
2. **Filter Logs**: Use the search box and dropdown filters to find specific logs
3. **View Details**: Click on any log entry to see detailed information
4. **Refresh**: Click the refresh button to get the latest logs

## File Structure

```
moderator/
├── lib/
│   ├── main.dart                 # Application entry point
│   ├── admin_screen.dart         # Main admin panel with navigation
│   ├── users_screen.dart         # Users management interface
│   ├── user_details_screen.dart  # Detailed user information view
│   ├── user_location_screen.dart # Map view for user location
│   ├── user_search_history_screen.dart # User search history
│   └── logs_screen.dart          # System logs monitoring
├── pubspec.yaml                  # Flutter dependencies
└── README.md                     # This file
```

## API Endpoints

The admin panel communicates with the backend through these endpoints:

### User Management
- `GET /admin/users` - Retrieve all users
- `DELETE /admin/user` - Delete a specific user
- `POST /register` - Create a new user (reused from main app)

### User Data
- `GET /admin/user/search_history` - Get user's search history
- `GET /admin/user/last_location` - Get user's last known location
- `GET /admin/user/locations` - Get all user location history
- `GET /admin/user/myplaces` - Get user's saved places

### System Monitoring
- `GET /admin/logs` - Retrieve system activity logs

## Security Notes

- This admin panel should only be accessible to authorized moderators
- Consider implementing authentication for the admin panel
- The panel has full access to user data and system logs
- User deletion is permanent and removes all associated data

## Troubleshooting

### Common Issues

1. **Connection Error**: Make sure the backend server is running on localhost:8080
2. **No Users Displayed**: Check if there are users in the database
3. **Map Not Loading**: Ensure Google Maps API key is configured
4. **Logs Not Loading**: Verify the app.log file exists and is readable

### Error Messages

- **"Failed to load users"**: Backend server may be down or endpoint not available
- **"No location found"**: User hasn't shared their location yet
- **"No search history"**: User hasn't performed any searches
- **"No logs found"**: Log file may be empty or not accessible

## Development

To modify the admin panel:

1. **Add New Features**: Create new screens in the `lib/` directory
2. **Update Navigation**: Modify `admin_screen.dart` to include new sections
3. **Add API Endpoints**: Update the backend to support new functionality
4. **Styling**: Modify the UI components to match your design requirements

## Support

For issues or questions about the admin panel, please refer to the main Looker project documentation or contact the development team. 