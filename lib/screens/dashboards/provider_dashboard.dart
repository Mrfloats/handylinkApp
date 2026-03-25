import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../chat/chat_screen.dart';
import '../profile/provider_profile_screen.dart';
import '../maps/live_tracking_screen.dart';
import '../../services/location_service.dart';

class ProviderDashboard extends StatefulWidget {
  @override
  State<ProviderDashboard> createState() => _ProviderDashboardState();
}

class _ProviderDashboardState extends State<ProviderDashboard> {
  final AuthService auth = AuthService();
  final BookingService _bookingService = BookingService();
  final LocationService _locationService = LocationService();

  @override
  void initState() {
    super.initState();
    _locationService.startTracking();
  }

  @override
  void dispose() {
    _locationService.stopTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Provider Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProviderProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChatScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => auth.logout(),
          )
        ],
      ),
      body: user == null
          ? const Center(child: Text("Not logged in."))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'Incoming Job Requests',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _bookingService.getProviderBookings(user.uid),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(child: Text('Error loading requests: ${snapshot.error}'));
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Text('No job requests yet.', style: TextStyle(color: Colors.grey)),
                        );
                      }

                      final bookings = snapshot.data!.docs;

                      return ListView.builder(
                        itemCount: bookings.length,
                        itemBuilder: (context, index) {
                          final booking = bookings[index];
                          final data = booking.data() as Map<String, dynamic>;
                          final docId = booking.id;
                          final clientId = data['clientId'] ?? '';
                          final clientName = data['clientName'] ?? 'Client';

                          final serviceName = data['serviceName'] ?? 'Service';
                          final description = data['description'] ?? 'No description';
                          final status = data['status'] ?? 'pending';
                          
                          // Handle dates safely depending on backend representation
                          final dateRaw = data['date'];
                          String dateString = 'Unknown Date';
                          if (dateRaw is Timestamp) {
                            dateString = dateRaw.toDate().toLocal().toString().split(' ')[0];
                          }

                          Color statusColor = Colors.orange;
                          if (status == 'accepted') statusColor = Colors.blue;
                          if (status == 'completed') statusColor = Colors.green;
                          if (status == 'rejected' || status == 'cancelled') statusColor = Colors.red;

                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        serviceName,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                                      ),
                                      Chip(
                                        label: Text(status.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12)),
                                        backgroundColor: statusColor,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text('Date: $dateString', style: const TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 8),
                                  Text(description),
                                  const SizedBox(height: 16),

                                  if (status == 'pending')
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        IconButton(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => LiveTrackingScreen(
                                                  targetUserId: clientId,
                                                  targetName: clientName,
                                                ),
                                              ),
                                            );
                                          },
                                          icon: const Icon(Icons.location_on, color: Colors.orange),
                                          tooltip: 'View Client Location',
                                        ),
                                        const Spacer(),
                                        TextButton(
                                          onPressed: () => _bookingService.updateBookingStatus(docId, 'rejected'),
                                          child: const Text('Reject', style: TextStyle(color: Colors.red)),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          onPressed: () => _bookingService.updateBookingStatus(docId, 'accepted'),
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                                          child: const Text('Accept', style: TextStyle(color: Colors.white)),
                                        ),
                                      ],
                                    )
                                  else if (status == 'rejected')
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        ElevatedButton(
                                          onPressed: () => _bookingService.updateBookingStatus(docId, 'accepted'),
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                                          child: const Text('Accept', style: TextStyle(color: Colors.white)),
                                        ),
                                      ],
                                    )
                                  else if (status == 'accepted')
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            TextButton(
                                              onPressed: () => _bookingService.updateBookingStatus(docId, 'cancelled'),
                                              child: const Text('Cancel', style: TextStyle(color: Colors.red)),
                                            ),
                                            const SizedBox(width: 8),
                                            ElevatedButton(
                                              onPressed: () => _bookingService.updateBookingStatus(docId, 'completed'),
                                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                              child: const Text('Mark Completed', style: TextStyle(color: Colors.white)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => LiveTrackingScreen(
                                                  targetUserId: clientId,
                                                  targetName: clientName,
                                                ),
                                              ),
                                            );
                                          },
                                          icon: const Icon(Icons.location_on, size: 16),
                                          label: const Text('Track Client'),
                                          style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.orange,
                                              foregroundColor: Colors.white),
                                        ),
                                      ],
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
              ],
            ),
    );
  }
}