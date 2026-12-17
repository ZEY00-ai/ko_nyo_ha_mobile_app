import 'package:flutter/material.dart';
import 'package:ko_nyo_ha_mobile_app/core/theme/app_theme.dart';
import 'package:ko_nyo_ha_mobile_app/features/menu/data/menu_model.dart';

class DeleteMenuDialog extends StatelessWidget {
  final MenuModel menu;

  const DeleteMenuDialog({super.key, required this.menu});

  static Future<bool> show(BuildContext context, MenuModel menu) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => DeleteMenuDialog(menu: menu),
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppTheme.errorColor),
          SizedBox(width: 8),
          Text(
            'Hapus Menu?',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      content: Text(
        'Menu "${menu.name}" akan dihapus permanen dari katalog dan kasir. Tindakan ini tidak dapat dibatalkan.',
        style: const TextStyle(fontSize: 13.5, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(
            'Batal',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.errorColor,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Hapus'),
        ),
      ],
    );
  }
}
