import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/tariff_model.dart';
import '../services/api_service.dart';

class VehicleEditPage extends StatefulWidget {
  final Vehicle vehicle;
  const VehicleEditPage({super.key, required this.vehicle});

  @override
  State<VehicleEditPage> createState() => _VehicleEditPageState();
}

class _VehicleEditPageState extends State<VehicleEditPage> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  bool _isLoading = false;

  late TextEditingController _nameController;
  late TextEditingController _numberController;
  late TextEditingController _ownerNameController;
  late TextEditingController _seatCountController;
  DateTime? _selectedLastFc;
  String? _selectedCategory;

  final List<String> _categories = ['tariff', 'attachment'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.vehicle.name);
    _numberController = TextEditingController(text: widget.vehicle.number);
    _ownerNameController = TextEditingController(
      text: widget.vehicle.ownerName,
    );
    _seatCountController = TextEditingController(
      text: widget.vehicle.seatCount?.toString() ?? '',
    );
    _selectedLastFc = widget.vehicle.lastFc;
    _selectedCategory = widget.vehicle.category;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    _ownerNameController.dispose();
    _seatCountController.dispose();
    super.dispose();
  }

  Future<void> _selectLastFc(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedLastFc ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF3B82F6),
              onPrimary: Colors.white,
              surface: Color(0xFF1E293B),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedLastFc) {
      setState(() => _selectedLastFc = picked);
    }
  }

  Future<void> _updateVehicle() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLastFc == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select Last FC date')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final updatedData = {
      'name': _nameController.text.trim(),
      'number': _numberController.text.trim(),
      'ownerName': _ownerNameController.text.trim(),
      'seatCount': int.tryParse(_seatCountController.text) ?? 0,
      'lastFc': _selectedLastFc?.toIso8601String(),
      'category': _selectedCategory,
    };

    final success = await _apiService.updateVehicle(
      widget.vehicle.id,
      updatedData,
    );

    setState(() => _isLoading = false);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vehicle updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update vehicle.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E172A),
      appBar: AppBar(
        title: const Text('Edit Vehicle'),
        backgroundColor: const Color(0xFF0E172A),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _buildSectionHeader('VEHICLE INFORMATION'),
                  _buildTextField(
                    _nameController,
                    'Model Name',
                    Icons.directions_car_rounded,
                  ),
                  _buildTextField(
                    _numberController,
                    'Vehicle Number',
                    Icons.pin_outlined,
                  ),
                  _buildTextField(
                    _ownerNameController,
                    'Owner Name',
                    Icons.person_outline,
                  ),
                  _buildTextField(
                    _seatCountController,
                    'Seat Count',
                    Icons.event_seat_rounded,
                    keyboardType: TextInputType.number,
                  ),
                  _buildDatePickerField(
                    'Last FC Date',
                    _selectedLastFc,
                    Icons.calendar_today_rounded,
                    () => _selectLastFc(context),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionHeader('CATEGORY'),
                  _buildCategoryDropdown(),
                ],
              ),
            ),
      bottomNavigationBar: _isLoading
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              child: ElevatedButton(
                onPressed: _updateVehicle,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'SAVE CHANGES',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF3B82F6),
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white54, fontSize: 14),
          prefixIcon: Icon(icon, color: Colors.white38, size: 20),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Please enter $label';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildDatePickerField(
    String label,
    DateTime? selectedDate,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GestureDetector(
        onTap: onTap,
        child: AbsorbPointer(
          child: TextFormField(
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: label,
              labelStyle: const TextStyle(color: Colors.white54, fontSize: 14),
              prefixIcon: Icon(icon, color: Colors.white38, size: 20),
              hintText: selectedDate == null ? 'Select Date' : null,
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 15),
              filled: true,
              fillColor: Colors.white.withOpacity(0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: Color(0xFF3B82F6),
                  width: 1,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
            ),
            controller: TextEditingController(
              text: selectedDate == null
                  ? ''
                  : DateFormat('dd/MM/yyyy').format(selectedDate),
            ),
            validator: (value) {
              if (selectedDate == null) {
                return 'Please select $label';
              }
              return null;
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _categories.contains(_selectedCategory)
              ? _selectedCategory
              : null,
          hint: const Text(
            'Select Category',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white, fontSize: 15),
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white38,
          ),
          onChanged: (value) => setState(() => _selectedCategory = value),
          items: _categories.map((String category) {
            return DropdownMenuItem<String>(
              value: category,
              child: Text(category[0].toUpperCase() + category.substring(1)),
            );
          }).toList(),
        ),
      ),
    );
  }
}
