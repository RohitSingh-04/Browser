import 'package:flutter/material.dart';
import '../models/quick_link.dart';

class AddEditLinkDialog extends StatefulWidget {
  final QuickLink? linkToEdit;
  final Function(QuickLink) onSave;

  const AddEditLinkDialog({
    super.key,
    this.linkToEdit,
    required this.onSave,
  });

  @override
  State<AddEditLinkDialog> createState() => _AddEditLinkDialogState();
}

class _AddEditLinkDialogState extends State<AddEditLinkDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _urlController;
  late int _selectedColor;
  late int _selectedIconCode;

  final List<int> _colors = [
    0xFF4285F4, // Blue
    0xFF00C853, // Green
    0xFFFF3D00, // Orange
    0xFF9C27B0, // Purple
    0xFFE91E63, // Pink
    0xFF00BCD4, // Cyan
    0xFFFFD600, // Amber
    0xFF212121, // Black
  ];

  final List<IconData> _icons = [
    Icons.language_rounded,
    Icons.search_rounded,
    Icons.shield_moon_rounded,
    Icons.play_circle_fill_rounded,
    Icons.camera_alt_rounded,
    Icons.tag_rounded,
    Icons.code_rounded,
    Icons.lock_rounded,
    Icons.mail_rounded,
    Icons.cloud_rounded,
    Icons.bookmark_rounded,
    Icons.forum_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.linkToEdit?.title ?? '');
    _urlController =
        TextEditingController(text: widget.linkToEdit?.url ?? 'https://');
    _selectedColor = widget.linkToEdit?.colorValue ?? _colors.first;
    _selectedIconCode =
        widget.linkToEdit?.iconCodePoint ?? _icons.first.codePoint;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      String url = _urlController.text.trim();
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'https://$url';
      }

      final link = QuickLink(
        id: widget.linkToEdit?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        url: url,
        iconCodePoint: _selectedIconCode,
        colorValue: _selectedColor,
        isDefault: false,
      );

      widget.onSave(link);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.linkToEdit != null;

    return AlertDialog(
      backgroundColor: const Color(0xFF161B22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withOpacity(0.12)),
      ),
      title: Text(
        isEditing ? 'Edit Shortcut' : 'Add Personalized Link',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Title / Name',
                  labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                  hintText: 'e.g. ProtonMail, GitHub',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                  prefixIcon:
                      const Icon(Icons.title_rounded, color: Colors.blueAccent),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _urlController,
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'Website URL',
                  labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                  hintText: 'e.g. https://duckduckgo.com',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                  prefixIcon:
                      const Icon(Icons.link_rounded, color: Colors.blueAccent),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a valid URL';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              const Text(
                'Choose Icon:',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _icons.map((icon) {
                  final isSelected = _selectedIconCode == icon.codePoint;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedIconCode = icon.codePoint;
                      });
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.blueAccent.withOpacity(0.3)
                            : Colors.white.withOpacity(0.05),
                        border: Border.all(
                          color: isSelected
                              ? Colors.blueAccent
                              : Colors.transparent,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        color: isSelected ? Colors.blueAccent : Colors.white70,
                        size: 22,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tile Accent Color:',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: _colors.map((c) {
                  final isSelected = _selectedColor == c;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedColor = c;
                      });
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              isSelected ? Colors.white : Colors.transparent,
                          width: 2.5,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: Color(c).withOpacity(0.6),
                                  blurRadius: 8,
                                )
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(Icons.check,
                              size: 18, color: Colors.white)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(isEditing ? 'Save Changes' : 'Add Shortcut'),
        ),
      ],
    );
  }
}
