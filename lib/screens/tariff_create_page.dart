import 'package:flutter/material.dart';
import '../models/tariff_model.dart';
import '../services/api_service.dart';

class TariffCreatePage extends StatefulWidget {
  final List<String>? existingVehicleIds;
  const TariffCreatePage({super.key, this.existingVehicleIds});

  @override
  State<TariffCreatePage> createState() => _TariffCreatePageState();
}

class _TariffCreatePageState extends State<TariffCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  bool _isFetchingVehicles = true;

  List<Vehicle> _availableVehicles = [];
  String? _selectedVehicleId;

  // Controllers
  final _onewayRateController = TextEditingController(text: '0');
  final _onewayBataController = TextEditingController(text: '0');
  final _onewayMinDistController = TextEditingController(text: '0');
  final _onewayExtrasController = TextEditingController();

  final _roundtripRateController = TextEditingController(text: '0');
  final _roundtripBataController = TextEditingController(text: '0');
  final _roundtripMinDistController = TextEditingController(text: '0');
  final _roundtripExtrasController = TextEditingController();

  final _packageRateController = TextEditingController(text: '0');
  final _packageHoursController = TextEditingController(text: '0');
  final _packageKmController = TextEditingController(text: '0');
  final _packageBataController = TextEditingController(text: '0');
  final _packageExtraKmController = TextEditingController(text: '0');
  final _packageExtraHourController = TextEditingController(text: '0');
  final _packageNightBataController = TextEditingController(text: '0');
  final _packageExtrasController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchVehicles();
  }

  Future<void> _fetchVehicles() async {
    setState(() => _isFetchingVehicles = true);
    try {
      Set<String> existingTariffVehicleIds;

      if (widget.existingVehicleIds != null) {
        existingTariffVehicleIds = widget.existingVehicleIds!.toSet();
      } else {
        final tariffs = await _apiService.getTariffs();
        existingTariffVehicleIds = tariffs.map((t) => t.vehicle.id).toSet();
      }

      final allVehicles = await _apiService.getVehicles();

      setState(() {
        _availableVehicles = allVehicles
            .where(
              (v) =>
                  !existingTariffVehicleIds.contains(v.id) &&
                  v.category == 'tariff',
            )
            .toList();
        _isFetchingVehicles = false;
      });
    } catch (e) {
      setState(() => _isFetchingVehicles = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching vehicles: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _onewayRateController.dispose();
    _onewayBataController.dispose();
    _onewayMinDistController.dispose();
    _onewayExtrasController.dispose();
    _roundtripRateController.dispose();
    _roundtripBataController.dispose();
    _roundtripMinDistController.dispose();
    _roundtripExtrasController.dispose();
    _packageRateController.dispose();
    _packageHoursController.dispose();
    _packageKmController.dispose();
    _packageBataController.dispose();
    _packageExtraKmController.dispose();
    _packageExtraHourController.dispose();
    _packageNightBataController.dispose();
    _packageExtrasController.dispose();
    super.dispose();
  }

  Future<void> _createTariff() async {
    if (_selectedVehicleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a vehicle'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final newData = {
      'vehicle': _selectedVehicleId,
      'oneway': {
        'perKmRate': double.parse(_onewayRateController.text),
        'bata': double.parse(_onewayBataController.text),
        'minDistance': double.parse(_onewayMinDistController.text),
        'extras': _onewayExtrasController.text,
      },
      'roundtrip': {
        'perKmRate': double.parse(_roundtripRateController.text),
        'bata': double.parse(_roundtripBataController.text),
        'minDistance': double.parse(_roundtripMinDistController.text),
        'extras': _roundtripExtrasController.text,
      },
      'packages': {
        'perHourRate': double.parse(_packageRateController.text),
        'hours': int.parse(_packageHoursController.text),
        'km': int.parse(_packageKmController.text),
        'bata': double.parse(_packageBataController.text),
        'extraKmRate': double.parse(_packageExtraKmController.text),
        'extraHourRate': double.parse(_packageExtraHourController.text),
        'nightBata': double.parse(_packageNightBataController.text),
        'extras': _packageExtrasController.text,
      },
    };

    final success = await _apiService.createTariff(newData);

    setState(() => _isLoading = false);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tariff created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to create tariff.'),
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
        title: const Text('Create New Tariff'),
        backgroundColor: const Color(0xFF0E172A),
        elevation: 0,
      ),
      body: _isLoading || _isFetchingVehicles
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSectionHeader('SELECT VEHICLE'),
                  _buildVehicleDropdown(),
                  const SizedBox(height: 24),

                  _buildSectionHeader('ONE WAY'),
                  _buildTextField(
                    _onewayRateController,
                    'Per KM Rate',
                    Icons.speed,
                  ),
                  _buildTextField(
                    _onewayBataController,
                    'Driver Bata',
                    Icons.person_outline,
                  ),
                  _buildTextField(
                    _onewayMinDistController,
                    'Min Distance (KM)',
                    Icons.straighten,
                  ),
                  _buildTextField(
                    _onewayExtrasController,
                    'Extras / Notes',
                    Icons.info_outline,
                    isNumeric: false,
                    isRequired: false,
                  ),

                  const SizedBox(height: 32),
                  _buildSectionHeader('ROUND TRIP'),
                  _buildTextField(
                    _roundtripRateController,
                    'Per KM Rate',
                    Icons.sync,
                  ),
                  _buildTextField(
                    _roundtripBataController,
                    'Driver Bata',
                    Icons.person_outline,
                  ),
                  _buildTextField(
                    _roundtripMinDistController,
                    'Min Distance (KM)',
                    Icons.straighten,
                  ),
                  _buildTextField(
                    _roundtripExtrasController,
                    'Extras / Notes',
                    Icons.info_outline,
                    isNumeric: false,
                    isRequired: false,
                  ),

                  const SizedBox(height: 32),
                  _buildSectionHeader('PACKAGES'),
                  _buildTextField(
                    _packageRateController,
                    'Per Hour Rate',
                    Icons.timer_outlined,
                  ),
                  _buildTextField(
                    _packageHoursController,
                    'Base Hours',
                    Icons.hourglass_empty,
                  ),
                  _buildTextField(
                    _packageKmController,
                    'Base KM',
                    Icons.map_outlined,
                  ),
                  _buildTextField(
                    _packageBataController,
                    'Driver Bata',
                    Icons.person_outline,
                  ),
                  _buildTextField(
                    _packageExtraKmController,
                    'Extra KM Rate',
                    Icons.add_road,
                  ),
                  _buildTextField(
                    _packageExtraHourController,
                    'Extra Hour Rate',
                    Icons.more_time,
                  ),
                  _buildTextField(
                    _packageNightBataController,
                    'Night Bata',
                    Icons.nightlight_round,
                  ),
                  _buildTextField(
                    _packageExtrasController,
                    'Extras / Notes',
                    Icons.info_outline,
                    isNumeric: false,
                    isRequired: false,
                  ),
                ],
              ),
            ),
      bottomNavigationBar: _isLoading || _isFetchingVehicles
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: ElevatedButton(
                onPressed: _createTariff,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'CREATE TARIFF',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildVehicleDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedVehicleId,
          hint: const Text(
            'Select a vehicle',
            style: TextStyle(color: Colors.white54),
          ),
          dropdownColor: const Color(0xFF1E293B),
          style: const TextStyle(color: Colors.white),
          isExpanded: true,
          onChanged: (value) => setState(() => _selectedVehicleId = value),
          items: _availableVehicles
              .map(
                (v) => DropdownMenuItem(
                  value: v.id,
                  child: Text('${v.name} (${v.number ?? "No Number"})'),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isNumeric = true,
    bool isRequired = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white54),
          prefixIcon: Icon(icon, color: Colors.white38, size: 20),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF3B82F6)),
          ),
        ),
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) {
            return 'Please enter $label';
          }
          if (isNumeric &&
              value != null &&
              value.isNotEmpty &&
              double.tryParse(value) == null) {
            return 'Enter a valid number';
          }
          return null;
        },
      ),
    );
  }
}
