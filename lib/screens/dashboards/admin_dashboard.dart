import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/payment_service.dart';
import '../../services/booking_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDashboard extends StatelessWidget {
  final AuthService auth = AuthService();
  final PaymentService _paymentService = PaymentService();
  final BookingService _bookingService = BookingService();

  AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => auth.logout(),
          )
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24.0),
            color: Colors.blueGrey.shade50,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Escrow Management",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  "Monitor held funds and resolve disputes.",
                  style: TextStyle(color: Colors.blueGrey),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('escrows')
                  .where('status', isEqualTo: 'held')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.verified_user, size: 64, color: Colors.green),
                        SizedBox(height: 16),
                        Text("No active escrows requiring attention.", style: TextStyle(fontSize: 16)),
                      ],
                    ),
                  );
                }

                final escrows = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: escrows.length,
                  itemBuilder: (context, index) {
                    final data = escrows[index].data() as Map<String, dynamic>;
                    final bookingId = escrows[index].id;
                    final amount = (data['amount'] ?? 0).toDouble();
                    final clientId = data['clientId'] ?? 'Unknown';
                    final providerId = data['providerId'] ?? 'Unknown';

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      elevation: 2,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange.shade100,
                          child: const Icon(Icons.lock, color: Colors.orange),
                        ),
                        title: Text("Escrow: \$${amount.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Booking ID: $bookingId"),
                              Text("Client: $clientId", style: const TextStyle(fontSize: 12)),
                              Text("Provider: $providerId", style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            try {
                              if (action == 'release') {
                                await _paymentService.releaseFundsToProvider(bookingId);
                                await _bookingService.updateBookingStatus(bookingId, 'completed');
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Funds released to provider!")));
                              } else if (action == 'refund') {
                                await _paymentService.refundFundsToClient(bookingId);
                                await _bookingService.updateBookingStatus(bookingId, 'cancelled');
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Funds refunded to client!")));
                              }
                            } catch (e) {
                              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                            }
                          },
                          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                            const PopupMenuItem<String>(
                              value: 'release',
                              child: Row(
                                children: [
                                  Icon(Icons.check_circle, color: Colors.green, size: 20),
                                  SizedBox(width: 8),
                                  Text('Force Release to Provider'),
                                ],
                              ),
                            ),
                            const PopupMenuItem<String>(
                              value: 'refund',
                              child: Row(
                                children: [
                                  Icon(Icons.cancel, color: Colors.red, size: 20),
                                  SizedBox(width: 8),
                                  Text('Force Refund to Client'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }
}