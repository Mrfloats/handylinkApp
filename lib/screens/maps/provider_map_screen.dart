import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../profile/public_provider_profile_screen.dart';

class ProviderMapScreen extends StatefulWidget {
  const ProviderMapScreen({Key? key}) : super(key: key);

  @override
  State<ProviderMapScreen> createState() => _ProviderMapScreenState();
}

class _ProviderMapScreenState extends State<ProviderMapScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentLocation;

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  Future<void> _determinePosition() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low);
      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
        });
      }
    } catch (e) {
      print("Could not get current location: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Providers'),
        backgroundColor: Colors.blueAccent,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'provider')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _currentLocation == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Error loading providers.'));
          }

          final providers = snapshot.data?.docs ?? [];
          final activeProviders = providers.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['latitude'] != null && data['longitude'] != null;
          }).toList();

          List<Marker> markers = [];
          for (var provider in activeProviders) {
            final data = provider.data() as Map<String, dynamic>;
            final lat = (data['latitude'] as num).toDouble();
            final lng = (data['longitude'] as num).toDouble();
            final providerName = data['name'] ?? 'Provider';

            markers.add(
              Marker(
                point: LatLng(lat, lng),
                width: 120,
                height: 100,
                child: GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      builder: (ctx) => _buildProviderSheet(provider),
                      backgroundColor: Colors.transparent
                    );
                  },
                  child: Column(
                    children: [
                      const Icon(Icons.location_on, color: Colors.blue, size: 40),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
                        ),
                        child: Text(
                          providerName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          // Show client's current location marker
          if (_currentLocation != null) {
            markers.add(
              Marker(
                point: _currentLocation!,
                width: 80,
                height: 80,
                child: const Column(
                  children: [
                    Icon(Icons.person_pin_circle, color: Colors.green, size: 40),
                    Text('You', style: TextStyle(fontWeight: FontWeight.bold, backgroundColor: Colors.white)),
                  ],
                ),
              ),
            );
          }

          final initialCenter = _currentLocation ?? (markers.isNotEmpty ? markers.first.point : const LatLng(0, 0));

          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 13.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.handylink',
              ),
              MarkerLayer(markers: markers),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProviderSheet(DocumentSnapshot providerDoc) {
    final data = providerDoc.data() as Map<String, dynamic>;
    final providerId = providerDoc.id;
    final providerName = data['name'] ?? 'Provider';
    final serviceName = data['serviceType'] ?? 'General Handyman Service';
    final rating = (data['rating'] ?? 0).toDouble();
    final totalReviews = data['totalReviews'] ?? 0;
    final profileImageUrl = data['profileImageUrl'];
    final isVerified = data['isVerified'] == true;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
               CircleAvatar(
                radius: 30,
                backgroundColor: Colors.blue[100],
                backgroundImage: profileImageUrl != null ? NetworkImage(profileImageUrl) : null,
                child: profileImageUrl == null ? const Icon(Icons.engineering, color: Colors.blue, size: 30) : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(providerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        if (isVerified) ...const [
                          SizedBox(width: 4),
                          Icon(Icons.verified, color: Colors.blue, size: 16),
                        ],
                      ],
                    ),
                    Text(serviceName, style: TextStyle(color: Colors.grey[700])),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text('$rating ($totalReviews)'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Close bottom sheet
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PublicProviderProfileScreen(
                      providerId: providerId,
                      providerName: providerName,
                      serviceName: serviceName,
                      rating: rating,
                      totalReviews: totalReviews,
                      profileImageUrl: profileImageUrl,
                      isVerified: isVerified,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('View Profile & Book', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
