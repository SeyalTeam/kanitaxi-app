import 'package:flutter/material.dart';
import '../models/tariff_model.dart';
import '../services/api_service.dart';

class TariffEditPage extends StatefulWidget {
  final Tariff tariff;

  const TariffEditPage({super.key, required this.tariff});

  @override
  State<TariffEditPage> createState() => _TariffEditPageState();
}

class _TariffEditPageState extends State<TariffEditPage> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  bool _isLoading = false;

  // Controllers
  late TextEditingController _onewayRateController;
  late TextEditingController _onewayBataController;
  late TextEditingController _onewayMinDistController;
  late TextEditingController _onewayExtrasController;

  late TextEditingController _roundtripRateController;
  late TextEditingController _roundtripBataController;
  late TextEditingController _roundtripMinDistController;
  late TextEditingController _roundtripExtrasController;

  late TextEditingController _packageRateController;
  late TextEditingController _packageHoursController;
  late TextEditingController _packageKmController;
  late TextEditingController _packageBataController;
  late TextEditingController _packageExtraKmController;
  late TextEditingController _packageExtraHourController;
  late TextEditingController _packageNightBataController;
  late TextEditingController _packageExtrasController;

  @override
  void initState() {
    super.initState();
    _onewayRateController = TextEditingController(
      text: widget.tariff.oneway.perKmRate.toString(),
    );
    _onewayBataController = TextEditingController(
      text: widget.tariff.oneway.bata.toString(),
    );
    _onewayMinDistController = TextEditingController(
      text: widget.tariff.oneway.minDistance.toString(),
    );
    _onewayExtrasController = TextEditingController(
      text: widget.tariff.oneway.extras ?? '',
    );

    _roundtripRateController = TextEditingController(
      text: widget.tariff.roundtrip.perKmRate.toString(),
    );
    _roundtripBataController = TextEditingController(
      text: widget.tariff.roundtrip.bata.toString(),
    );
    _roundtripMinDistController = TextEditingController(
      text: widget.tariff.roundtrip.minDistance.toString(),
    );
    _roundtripExtrasController = TextEditingController(
      text: widget.tariff.roundtrip.extras ?? '',
    );

    _packageRateController = TextEditingController(
      text: widget.tariff.packages.perHourRate.toString(),
    );
    _packageHoursController = TextEditingController(
      text: widget.tariff.packages.hours.toString(),
    );
    _packageKmController = TextEditingController(
      text: widget.tariff.packages.km.toString(),
    );
    _packageBataController = TextEditingController(
      text: widget.tariff.packages.bata.toString(),
    );
    _packageExtraKmController = TextEditingController(
      text: widget.tariff.packages.extraKmRate.toString(),
    );
    _packageExtraHourController = TextEditingController(
      text: widget.tariff.packages.extraHourRate.toString(),
    );
    _packageNightBataController = TextEditingController(
      text: widget.tariff.packages.nightBata.toString(),
    );
    _packageExtrasController = TextEditingController(
      text: widget.tariff.packages.extras ?? '',
    );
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

  Future<void> _updateTariff() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final updatedData = {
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

    final success = await _apiService.updateTariff(
      widget.tariff.id,
      updatedData,
    );

    setState(() => _isLoading = false);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tariff updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update tariff.'),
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
        title: Text('Edit ${widget.tariff.vehicle.name}'),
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
                padding: const EdgeInsets.all(16),
                children: [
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

                  const SizedBox(height: 48),
                  ElevatedButton(
                    onPressed: _updateTariff,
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
                      'UPDATE TARIFF',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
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
