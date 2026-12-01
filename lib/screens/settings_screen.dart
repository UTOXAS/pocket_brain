import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../utils/constants.dart';
import 'auth_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedInAsync = ref.watch(isLoggedInProvider);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('PocketBrain', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('Local-first • Essential Cloud Sync'),
          const Divider(height: 32),
          loggedInAsync.when(
            data: (loggedIn) {
              if (loggedIn) {
                return Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person),
                      title: const Text('Account'),
                      subtitle: const Text('Logged in'),
                      trailing: TextButton(
                        onPressed: () async {
                          await ref.read(authRepositoryProvider).logout();
                          ref.invalidate(isLoggedInProvider);
                        },
                        child: const Text('Logout'),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.cloud_sync),
                      title: const Text('Force Sync Now'),
                      subtitle: const Text('Push pending changes then pull'),
                      onTap: () async {
                        try {
                          await ref.read(syncServiceProvider).syncNow();
                          ref.invalidate(pendingCountProvider);
                          ref.invalidate(notesProvider);
                          ref.invalidate(tasksProvider);
                          ref.invalidate(memosProvider);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Sync completed')),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Sync failed: $e')),
                            );
                          }
                        }
                      },
                    ),
                  ],
                );
              }
              return ListTile(
                leading: const Icon(Icons.login),
                title: const Text('Sign in / Register'),
                subtitle: const Text('Required for cloud sync & AI'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  ).then((_) => ref.invalidate(isLoggedInProvider));
                },
              );
            },
            loading: () => const ListTile(title: Text('Checking auth…')),
            error: (_, __) => const SizedBox.shrink(),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            subtitle: Text(
              'v1.0.0 • Gemini model: ${AppConstants.geminiModel}',
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'AI & sync use the PocketBrain backend.\n'
            'Set API_BASE_URL and GEMINI_API_KEY via --dart-define if needed.',
            style: TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
