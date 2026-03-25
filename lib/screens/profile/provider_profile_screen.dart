import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../services/review_service.dart';
import '../../services/imgbb_service.dart';
import 'package:intl/intl.dart';

class ProviderProfileScreen extends StatefulWidget {
  const ProviderProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();
  final ReviewService _reviewService = ReviewService();
  final ImgbbService _imgbbService = ImgbbService();
  final ImagePicker _picker = ImagePicker();
  
  String? _userId;
  DocumentSnapshot? _userDoc;

  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;
  bool _isLoading = false;
  bool _isUploadingImage = false;

  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _serviceTypeController = TextEditingController();
  final TextEditingController _rateController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _userId = _authService.currentUser?.uid;
  }

  @override
  void dispose() {
    _bioController.dispose();
    _serviceTypeController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  void _populateFields() {
    if (_userDoc != null && _userDoc!.data() != null) {
      final data = _userDoc!.data() as Map<String, dynamic>;
      _bioController.text = data['bio'] ?? '';
      _serviceTypeController.text = data['serviceType'] ?? '';
      _rateController.text = data['hourlyRate']?.toString() ?? '';
    }
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate() && _userId != null) {
      setState(() {
        _isLoading = true;
      });

      try {
        await _userService.updateUserProfile(_userId!, {
          'bio': _bioController.text.trim(),
          'serviceType': _serviceTypeController.text.trim(),
          'hourlyRate': double.tryParse(_rateController.text.trim()) ?? 0.0,
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile updated successfully!')),
          );
          setState(() {
            _isEditing = false;
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update profile: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _pickAndUploadImage() async {
    if (_userId == null) return;

    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
      
      if (pickedFile != null) {
        setState(() {
          _isUploadingImage = true;
        });

        // Upload to ImgBB
        final File imageFile = File(pickedFile.path);
        final String downloadUrl = await _imgbbService.uploadImage(imageFile);

        // Update Firestore user document
        await _userService.updateUserProfile(_userId!, {
          'profileImageUrl': downloadUrl,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile picture updated successfully!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update picture: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Profile')),
        body: const Center(child: Text('User not logged in.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                _populateFields();
                setState(() {
                  _isEditing = true;
                });
              },
            ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _userService.getUserProfile(_userId!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('User profile not found.'));
          }

          _userDoc = snapshot.data;
          final userData = _userDoc!.data() as Map<String, dynamic>;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage: userData['profileImageUrl'] != null 
                              ? NetworkImage(userData['profileImageUrl']) 
                              : null,
                          child: userData['profileImageUrl'] == null
                              ? const Icon(Icons.engineering, size: 50, color: Colors.grey)
                              : null,
                        ),
                        if (_isEditing)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: _isUploadingImage 
                              ? const CircularProgressIndicator() 
                              : CircleAvatar(
                                  backgroundColor: Colors.blue,
                                  radius: 18,
                                  child: IconButton(
                                    icon: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                                    padding: EdgeInsets.zero,
                                    onPressed: _pickAndUploadImage,
                                  ),
                                ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          userData['rating']?.toString() ?? '0.0',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Read-only fields
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        userData['name'] ?? 'Provider Name',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      if (userData['isVerified'] == true) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.verified, color: Colors.blue, size: 28),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildReadOnlyField('Email', userData['email'] ?? 'No Email'),
                  const SizedBox(height: 24),
                  
                  const Divider(),
                  const SizedBox(height: 24),
                  const Text(
                    'Professional Information',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),

                  // Editable fields
                  if (_isEditing) ...[
                    TextFormField(
                      controller: _serviceTypeController,
                      decoration: const InputDecoration(
                        labelText: 'Service Specialization',
                        border: OutlineInputBorder(),
                        hintText: 'e.g. Plumbing, Electrical, General',
                      ),
                      validator: (value) => 
                          (value == null || value.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _rateController,
                      decoration: const InputDecoration(
                        labelText: 'Hourly Rate (\$)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) => 
                          (value == null || value.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _bioController,
                      decoration: const InputDecoration(
                        labelText: 'About Me (Bio)',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      maxLines: 4,
                    ),
                    const SizedBox(height: 24),
                    if (_isLoading)
                      const Center(child: CircularProgressIndicator())
                    else
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _isEditing = false;
                                });
                              },
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _saveProfile,
                              child: const Text('Save Changes'),
                            ),
                          ),
                        ],
                      ),
                  ] else ...[
                    _buildReadOnlyField('Specialization', userData['serviceType'] ?? 'Not set'),
                    const SizedBox(height: 16),
                    _buildReadOnlyField('Hourly Rate', '\$${userData['hourlyRate'] ?? '0.0'} / hr'),
                    const SizedBox(height: 16),
                    _buildReadOnlyField('About Me', userData['bio'] ?? 'No bio provided.'),
                  ],
                  
                  // Reviews Section for the Provider
                  const SizedBox(height: 32),
                  const Divider(),
                  const SizedBox(height: 24),
                  const Text(
                    'Client Reviews',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  
                  StreamBuilder<QuerySnapshot>(
                    stream: _reviewService.getProviderReviews(_userId!),
                    builder: (context, reviewSnapshot) {
                      if (reviewSnapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      if (!reviewSnapshot.hasData || reviewSnapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text('No reviews yet.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
                          ),
                        );
                      }
                      
                      final reviews = reviewSnapshot.data!.docs;
                      
                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: reviews.length,
                        itemBuilder: (context, index) {
                          final reviewData = reviews[index].data() as Map<String, dynamic>;
                          final clientName = reviewData['clientName'] ?? 'Anonymous';
                          final comment = reviewData['comment'] ?? '';
                          final reviewRating = (reviewData['rating'] ?? 0).toDouble();
                          final date = (reviewData['timestamp'] as Timestamp?)?.toDate();
                          
                          String formattedDate = '';
                          if (date != null) {
                            formattedDate = DateFormat('MMM d, yyyy').format(date);
                          }
                          
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        clientName,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        formattedDate,
                                        style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: List.generate(5, (starIndex) {
                                      return Icon(
                                        starIndex < reviewRating ? Icons.star : Icons.star_border,
                                        color: Colors.amber,
                                        size: 16,
                                      );
                                    }),
                                  ),
                                  if (comment.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Text(comment),
                                  ]
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}
