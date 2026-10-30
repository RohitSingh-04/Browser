import 'package:flutter/material.dart';
import '../services/stealth_storage_service.dart';

class StealthPasscodeDialog extends StatefulWidget {
  final StealthStorageService storage;
  final VoidCallback onPasscodeChanged;

  const StealthPasscodeDialog({
    super.key,
    required this.storage,
    required this.onPasscodeChanged,
  });

  @override
  State<StealthPasscodeDialog> createState() => _StealthPasscodeDialogState();
}

class _StealthPasscodeDialogState extends State<StealthPasscodeDialog> {
  late TextEditingController _codeController;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _codeController =
        TextEditingController(text: widget.storage.getStealthPasscode());
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _save() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Passcode cannot be empty');
      return;
    }
    if (code.length < 3) {
      setState(() => _error = 'Passcode must be at least 3 characters');
      return;
    }

    await widget.storage.setStealthPasscode(code);
    widget.onPasscodeChanged();
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stealth passcode set to "$code"'),
          backgroundColor: const Color(0xFF00C853),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF161B22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withOpacity(0.12)),
      ),
      title: const Row(
        children: [
          Icon(Icons.vpn_key_rounded, color: Colors.amberAccent, size: 24),
          SizedBox(width: 10),
          Text(
            'Stealth Gate Passcode',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blueAccent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Colors.blueAccent, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'To unlock the Secret Instance, simply type this passcode into the URL bar of the normal browser and press Enter/Go.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _codeController,
            obscureText: _obscure,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              letterSpacing: 2,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              labelText: 'Stealth Passcode',
              labelStyle: const TextStyle(color: Colors.white70),
              errorText: _error,
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off : Icons.visibility,
                  color: Colors.white54,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Examples: #007, *#777#, stealth, 0000',
            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amberAccent,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Save Passcode',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
