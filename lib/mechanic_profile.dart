import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MechanicProfileScreen extends StatefulWidget {
  @override
  _MechanicProfileScreenState createState() => _MechanicProfileScreenState();
}

class _MechanicProfileScreenState extends State<MechanicProfileScreen> {
  Map<String, dynamic>? userData;
  String? userDocId;

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      final uid = currentUser.uid;

      final querySnapshot = await FirebaseFirestore.instance
          .collection('user')
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        if (!mounted) return;
        setState(() {
          userData = doc.data();
          userDocId = doc.id;
          userData!['vehicleTypes'] = userData!['vehicleTypes'] ?? [];
          userData!['docId'] = doc.id;
        });
        // print("User document ID: ${doc.id}");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "My Profile",
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.black,
        elevation: 0,
      ),
      body: userDocId == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Stack(
              children: [
                const CircleAvatar(
                  radius: 60,
                  backgroundImage: AssetImage('assets/mechanic_avatar.png'),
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
            const Text(
              'John Doe',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              'Certified Auto Mechanic',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
            const SizedBox(height: 30),

            // Editable tiles
            _buildInfoTile(
              icon: Icons.email,
              label: "Email",
              value: (userData?['email'] ?? '').toString(),
              editable: false,
            ),
            _buildInfoTile(
              icon: Icons.phone,
              label: "Phone",
              value: (userData?['mobile'] ?? '').toString(),
              editable: true,
              fieldKey: 'mobile',
              inputType: TextInputType.phone,
              validator: (v) {
                final val = v.trim();
                if (val.isEmpty) return 'Phone cannot be empty';
                final digitsOnly = RegExp(r'^[0-9+()\-\s]{7,}$');
                if (!digitsOnly.hasMatch(val)) {
                  return 'Enter a valid phone number';
                }
                return null;
              },
            ),
            _buildInfoTile(
              icon: Icons.location_on,
              label: "Location",
              value: (userData?['address'] ?? '').toString(),
              editable: true,
              fieldKey: 'address',
              inputType: TextInputType.streetAddress,
              validator: (v) {
                if (v.trim().isEmpty) return 'Location cannot be empty';
                return null;
              },
            ),
            _buildInfoTile(
              icon: Icons.cake,
              label: "Age",
                value: userData?['age'],
              editable: true,
              fieldKey: 'age',
              inputType: TextInputType.number,
              validator: (v) {
                final val = v.trim();
                if (val.isEmpty) return 'Age cannot be empty';
                final n = int.tryParse(val);
                if (n == null || n <= 0 || n > 120) {
                  return 'Enter a valid age (1–120)';
                }
                return null;
              },
              transformBeforeSave: (v) {
                // Store age as an int in Firestore if possible
                final n = int.tryParse(v.trim());
                return n ?? v.trim();
              },
            ),

            const SizedBox(height: 15),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                leading: const Icon(Icons.directions_car, color: Colors.green),
                title: const Text("Vehicle Types"),
                subtitle: Text(
                  (userData?['vehicleTypes'] as List<dynamic>?)?.join(', ') ??
                      'Not specified',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.edit, color: Colors.black54),
                  onPressed: _showVehicleTypeDialog,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Generic editable info tile
  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required dynamic value,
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
        subtitle: Text(value),
        trailing: editable
            ? IconButton(
          icon: const Icon(Icons.edit, color: Colors.black54),
          onPressed: () {
            _showEditFieldDialog(
              label: label,
              initial: display,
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

  /// Dialog to edit a single text/number field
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

                var newVal = controller.text;
                if (transformBeforeSave != null) {
                  newVal = transformBeforeSave(newVal);
                } else {
                  newVal = newVal.trim();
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

  void _showVehicleTypeDialog() {
    final List<String> options = [
      'Cars/Vans/ Cabs and Jeeps',
      'Three wheelers',
      'Motor Bikes',
      'Busses/ Lorries',
    ];

    List<String> selected = List<String>.from(userData?['vehicleTypes'] ?? []);

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Select Vehicle Types"),
              content: SingleChildScrollView(
                child: Column(
                  children: options.map((type) {
                    return CheckboxListTile(
                      title: Text(type),
                      value: selected.contains(type),
                      onChanged: (bool? value) {
                        setStateDialog(() {
                          if (value == true) {
                            if (!selected.contains(type)) selected.add(type);
                          } else {
                            selected.remove(type);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await _editVehicleTypes(selected);
                    if (!mounted) return;
                    Navigator.pop(context);
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _editVehicleTypes(List<String> selectedTypes) async {
    if (userDocId == null) return;

    await FirebaseFirestore.instance
        .collection('user')
        .doc(userDocId!)
        .update({'vehicleTypes': selectedTypes});

    if (!mounted) return;
    setState(() {
      userData ??= {};
      userData!['vehicleTypes'] = selectedTypes;
    });
  }
}
