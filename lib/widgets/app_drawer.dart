import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.imageCount,
    required this.videoCount,
    required this.onRefresh,
    required this.onOpenSaved,
  });

  final int imageCount;
  final int videoCount;
  final VoidCallback onRefresh;
  final VoidCallback onOpenSaved;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.archive_rounded,
                    size: 34,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Status Saver',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Save WhatsApp image and video statuses quickly',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text('Images'),
              trailing: Text('$imageCount'),
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: const Text('Videos'),
              trailing: Text('$videoCount'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.bookmark_outline),
              title: const Text('Saved Statuses'),
              onTap: () {
                Navigator.pop(context);
                onOpenSaved();
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh),
              title: const Text('Refresh Statuses'),
              onTap: () {
                Navigator.pop(context);
                onRefresh();
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About'),
              subtitle: const Text('Professional Status Saver UI'),
            ),
          ],
        ),
      ),
    );
  }
}
