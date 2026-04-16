import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AddRouteModal extends StatefulWidget {
  const AddRouteModal({super.key});

  @override
  _AddRouteModalState createState() => _AddRouteModalState();
}

class _AddRouteModalState extends State<AddRouteModal> {
  final _formKey = GlobalKey<FormState>();
  final _routeNumController = TextEditingController();
  final _fromEnController = TextEditingController();
  final _toEnController = TextEditingController();
  final _distanceController = TextEditingController();
  final _durationController = TextEditingController();
  bool isSaving = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isSaving = true);
    try {
      final response = await http.post(
        Uri.parse('$importurl/add-route'),
        body: {
          'route_num': _routeNumController.text,
          'from_en': _fromEnController.text,
          'to_en': _toEnController.text,
          'distance_km': _distanceController.text,
          'duration_minutes': _durationController.text,
        },
      );
      if (response.statusCode == 200) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Add New Route", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextFormField(controller: _routeNumController, decoration: const InputDecoration(labelText: "Route Number")),
              TextFormField(controller: _fromEnController, decoration: const InputDecoration(labelText: "From (English)")),
              TextFormField(controller: _toEnController, decoration: const InputDecoration(labelText: "To (English)")),
              TextFormField(controller: _distanceController, decoration: const InputDecoration(labelText: "Distance (km)"), keyboardType: TextInputType.number),
              TextFormField(controller: _durationController, decoration: const InputDecoration(labelText: "Duration (mins)"), keyboardType: TextInputType.number),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), padding: const EdgeInsets.all(15)),
                  child: isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text("Save Route", style: TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
