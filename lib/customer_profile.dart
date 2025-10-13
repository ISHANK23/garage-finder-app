// customer_profile.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({Key? key}) : super(key: key);

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  Map<String, dynamic>? userData;
  String? userDocId;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final querySnapshot = await FirebaseFirestore.instance
        .collection('user') // keep same collection name you already use
        .where('uid', isEqualTo: currentUser.uid)
        .limit(1)
        .get();

    if (!mounted) return;
    if (querySnapshot.docs.isNotEmpty) {
      final doc = querySnapshot.docs.first;
      setState(() {
        userData = doc.data();
        userDocId = doc.id;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = userDocId == null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Profile", style: TextStyle(fontSize: 16, color: Colors.white)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.black,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar + tiny edit badge (non-functional placeholder)
            Stack(
              children: [
                const CircleAvatar(
                  radius: 60,
                  backgroundImage: AssetImage('assets/customer_avatar.png'),
                ),
                Positioned(
                  bottom: 0,
                  right: 4,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.edit, color: Colors.green.shade700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Display name (fallback)
            Text(
              (userData?['name'] ?? 'Customer Name').toString(),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              'Valued Customer',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
            const SizedBox(height: 30),

            // Email (read-only)
            _buildInfoTile(
              icon: Icons.email,
              label: "Email",
              value: userData?['email'],
              editable: false,
            ),

            // Phone (editable)
            _buildInfoTile(
              icon: Icons.phone,
              label: "Phone",
              value: userData?['mobile'],
              editable: true,
              fieldKey: 'mobile',
              inputType: TextInputType.phone,
              validator: (v) {
                final val = v.trim();
                if (val.isEmpty) return 'Phone cannot be empty';
                if (!RegExp(r'^[0-9+()\-\s]{7,}$').hasMatch(val)) {
                  return 'Enter a valid phone number';
                }
                return null;
              },
            ),

            // Location (editable)
            _buildInfoTile(
              icon: Icons.location_on,
              label: "Location",
              value: userData?['address'],
              editable: true,
              fieldKey: 'address',
              inputType: TextInputType.streetAddress,
              validator: (v) => v.trim().isEmpty ? 'Location cannot be empty' : null,
            ),

            // Age (editable, stored as int when possible)
            // _buildInfoTile(
            //   icon: Icons.cake,
            //   label: "Age",
            //   value: userData?['age'], // may be int in Firestore
            //   editable: true,
            //   fieldKey: 'age',
            //   inputType: TextInputType.number,
            //   validator: (v) {
            //     final val = v.trim();
            //     if (val.isEmpty) return 'Age cannot be empty';
            //     final n = int.tryParse(val);
            //     if (n == null || n <= 0 || n > 120) return 'Enter a valid age (1–120)';
            //     return null;
            //   },
            //   transformBeforeSave: (v) => int.tryParse(v.trim()) ?? v.trim(),
            // ),

            const SizedBox(height: 20),

            // Optional: a sign out button (remove if not needed)
            // ElevatedButton.icon(
            //   onPressed: () async {
            //     await FirebaseAuth.instance.signOut();
            //     if (!mounted) return;
            //     Navigator.of(context).pop(); // or push to login
            //   },
            //   icon: const Icon(Icons.logout),
            //   label: const Text("Sign Out"),
            //   style: ElevatedButton.styleFrom(
            //     backgroundColor: Colors.red,
            //     foregroundColor: Colors.white,
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  /// Generic tile that accepts any value type and converts to String for display.
  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required dynamic value, // int/String/null
    bool editable = false,
    String? fieldKey,
    TextInputType inputType = TextInputType.text,
    String? Function(String v)? validator,
    dynamic Function(String v)? transformBeforeSave,
  }) {
    final display = value?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: Icon(icon, color: Colors.green),
        title: Text(label),
        subtitle: Text(display),
        trailing: editable
            ? IconButton(
          icon: const Icon(Icons.edit, color: Colors.black54),
          onPressed: () {
            _showEditFieldDialog(
              label: label,
              initial: display, // always String into dialog
              fieldKey: fieldKey!,
              inputType: inputType,
              validator: validator,
              transformBeforeSave: transformBeforeSave,
            );
          },
        )
            : null,
        onTap: editable
            ? () {
          _showEditFieldDialog(
            label: label,
            initial: display,
            fieldKey: fieldKey!,
            inputType: inputType,
            validator: validator,
            transformBeforeSave: transformBeforeSave,
          );
        }
            : null,
      ),
    );
  }

  /// Dialog to edit a single field (String input), with optional transform before saving.
  void _showEditFieldDialog({
    required String label,
    required String initial,
    required String fieldKey,
    TextInputType inputType = TextInputType.text,
    String? Function(String v)? validator,
    dynamic Function(String v)? transformBeforeSave,
  }) {
    final controller = TextEditingController(text: initial);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit $label'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              keyboardType: inputType,
              decoration: InputDecoration(
                hintText: 'Enter $label',
                border: const OutlineInputBorder(),
              ),
              validator: (val) => validator?.call(val ?? '') ?? null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState?.validate() != true) return;
                var newVal = controller.text.trim();
                if (transformBeforeSave != null) {
                  newVal = transformBeforeSave(newVal);
                }
                await _updateSingleField(fieldKey, newVal);
                if (!mounted) return;
                Navigator.pop(context);
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateSingleField(String fieldKey, dynamic value) async {
    if (userDocId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('user')
          .doc(userDocId!)
          .update({fieldKey: value});

      if (!mounted) return;
      setState(() {
        userData ??= {};
        userData![fieldKey] = value;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$fieldKey updated')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update $fieldKey: $e')),
      );
    }
  }
}
