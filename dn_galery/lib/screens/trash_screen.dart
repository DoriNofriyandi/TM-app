// Layar tong sampah aplikasi: foto yang dihapus disimpan 30 hari,
// bisa dikembalikan atau dihapus permanen.
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../gallery_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class TrashScreen extends StatelessWidget {
  final GalleryStore store;

  const TrashScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DnColors.background,
      appBar: AppBar(
        title: const Text('Tong Sampah'),
        actions: [
          TextButton(
            onPressed: store.trash.isEmpty
                ? null
                : () => _confirmEmpty(context),
            child: const Text(
              'Kosongkan',
              style: TextStyle(color: DnColors.destructive),
            ),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final items = store.trash;
          if (items.isEmpty) {
            return const DnEmptyState(
              icon: Icons.delete_outline,
              title: 'Tong sampah kosong',
              subtitle:
                  'Foto yang dihapus dari album akan tersimpan di sini '
                  'selama 30 hari sebelum dihapus permanen.',
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${items.length} foto • dihapus otomatis setelah 30 hari',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(
                    indent: 76,
                    height: 0.5,
                  ),
                  itemBuilder: (context, i) {
                    final item = items[i];
                    return _TrashTile(
                      item: item,
                      onRestore: () => _restore(context, item),
                      onDeleteForever: () => _deleteForever(context, item),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _restore(BuildContext context, TrashItem item) async {
    await store.restoreTrash(item.id);
    if (!context.mounted) return;
    showDnSnackBar(
      context,
      'Foto dikembalikan ke album "${item.originalAlbum}"',
    );
  }

  Future<void> _deleteForever(BuildContext context, TrashItem item) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus permanen?'),
        content: const Text(
          'Foto ini akan hilang selamanya dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Hapus Permanen',
              style: TextStyle(color: DnColors.destructive),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await store.deleteTrashForever(item.id);
    if (!context.mounted) return;
    showDnSnackBar(context, 'Foto dihapus permanen');
  }

  Future<void> _confirmEmpty(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kosongkan tong sampah?'),
        content: const Text(
          'Semua foto di tong sampah akan hilang selamanya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Kosongkan',
              style: TextStyle(color: DnColors.destructive),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await store.emptyTrash();
    if (!context.mounted) return;
    showDnSnackBar(context, 'Tong sampah dikosongkan');
  }
}

class _TrashTile extends StatelessWidget {
  final TrashItem item;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  const _TrashTile({
    required this.item,
    required this.onRestore,
    required this.onDeleteForever,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(item.path),
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              cacheWidth: 120,
              cacheHeight: 120,
              errorBuilder: (_, _, _) => Container(
                width: 60,
                height: 60,
                color: DnColors.groupedBackground,
                child: const Icon(
                  Icons.broken_image_outlined,
                  color: DnColors.placeholder,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  'Dari album "${item.originalAlbum}" • '
                  '${formatSize(item.sizeBytes)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Sisa ${item.daysLeft} hari',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: DnColors.destructive,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onRestore,
            child: const Text('Pulihkan'),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_forever_outlined,
              color: DnColors.destructive,
            ),
            tooltip: 'Hapus permanen',
            onPressed: onDeleteForever,
          ),
        ],
      ),
    );
  }
}
