import 'package:flutter/material.dart';
import '../models/job.dart';
import '../services/job_service.dart';
import '../widgets/job_card.dart';
import 'new_job_screen.dart';
import 'job_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Job> _jobs = [];
  List<Job> _filtered = [];
  bool _loading = true;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadJobs();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadJobs() async {
    setState(() => _loading = true);
    final jobs = await JobService.getAllJobs();
    setState(() {
      _jobs = jobs;
      _filtered = jobs;
      _loading = false;
    });
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
      _filtered = query.isEmpty
          ? _jobs
          : _jobs.where((j) =>
              j.title.toLowerCase().contains(query.toLowerCase()) ||
              j.location.toLowerCase().contains(query.toLowerCase()) ||
              j.summary.toLowerCase().contains(query.toLowerCase())).toList();
    });
  }

  Future<void> _deleteJob(Job job) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete job?'),
        content: Text('Remove "${job.title}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await JobService.deleteJob(job.id);
      _loadJobs();
    }
  }

  Future<void> _openNewJob() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const NewJobScreen()),
    );
    if (result == true) _loadJobs();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.bolt, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Text('FieldFlow AI', style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
        elevation: 0,
        backgroundColor: cs.surface,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchBar(
              controller: _searchCtrl,
              hintText: 'Search jobs…',
              leading: const Icon(Icons.search),
              trailing: [
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchCtrl.clear();
                      _onSearch('');
                    },
                  ),
              ],
              onChanged: _onSearch,
              elevation: const WidgetStatePropertyAll(1),
            ),
          ),

          // Stats strip
          if (_jobs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _StatBadge(
                    label: '${_jobs.length} job${_jobs.length == 1 ? '' : 's'}',
                    icon: Icons.work_outline,
                  ),
                  const SizedBox(width: 8),
                  _StatBadge(
                    label: '${_jobs.where((j) => j.priority == JobPriority.urgent || j.priority == JobPriority.high).length} high priority',
                    icon: Icons.warning_amber_outlined,
                    color: Colors.orange.shade100,
                  ),
                ],
              ),
            ),

          // Job list
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? _EmptyState(hasSearch: _searchQuery.isNotEmpty, onNewJob: _openNewJob)
                    : RefreshIndicator(
                        onRefresh: _loadJobs,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 100),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) => JobCard(
                            job: _filtered[i],
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => JobDetailScreen(job: _filtered[i]),
                                ),
                              );
                              _loadJobs();
                            },
                            onDelete: () => _deleteJob(_filtered[i]),
                          ),
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewJob,
        icon: const Icon(Icons.add),
        label: const Text('New Job'),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;
  const _StatBadge({required this.label, required this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color ?? cs.primaryContainer.withOpacity(0.4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: cs.primary),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool hasSearch;
  final VoidCallback onNewJob;
  const _EmptyState({required this.hasSearch, required this.onNewJob});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasSearch ? Icons.search_off : Icons.work_outline,
              size: 64, color: cs.outline.withOpacity(0.4),
            ),
            const SizedBox(height: 16),
            Text(
              hasSearch ? 'No jobs match your search' : 'No jobs yet',
              style: tt.titleMedium?.copyWith(color: cs.outline),
            ),
            const SizedBox(height: 8),
            Text(
              hasSearch
                  ? 'Try a different search term'
                  : 'Tap + New Job to capture your first field job',
              style: tt.bodyMedium?.copyWith(color: cs.outline.withOpacity(0.7)),
              textAlign: TextAlign.center,
            ),
            if (!hasSearch) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onNewJob,
                icon: const Icon(Icons.add),
                label: const Text('Start First Job'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
