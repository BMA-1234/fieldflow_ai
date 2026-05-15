import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../models/job.dart';
import '../services/job_service.dart';
import '../services/ai_service.dart';

class JobDetailScreen extends StatefulWidget {
  final Job job;
  final bool isNew;

  const JobDetailScreen({super.key, required this.job, this.isNew = false});

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  late Job _job;
  bool _saving = false;
  bool _regenerating = false;

  @override
  void initState() {
    super.initState();
    _job = widget.job;
  }

  Future<void> _saveJob() async {
    setState(() => _saving = true);
    try {
      await JobService.saveJob(_job.copyWith(status: JobStatus.processed));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Job saved successfully')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _updateAndSave() async {
    setState(() => _saving = true);
    try {
      await JobService.updateJob(_job);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Changes saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _regenerateFollowUp(String tone) async {
    setState(() => _regenerating = true);
    try {
      final msg = await AIService.regenerateFollowUp(job: _job, tone: tone);
      setState(() => _job = _job.copyWith(followUpMessage: msg));
      if (!widget.isNew) await _updateAndSave();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')),
              backgroundColor: Colors.red.shade700),
        );
      }
    } finally {
      if (mounted) setState(() => _regenerating = false);
    }
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 2)),
    );
  }

  void _shareFollowUp() {
    Share.share(_job.followUpMessage, subject: 'Follow-up: ${_job.title}');
  }

  Color _priorityColor() {
    switch (_job.priority) {
      case JobPriority.urgent: return Colors.red.shade400;
      case JobPriority.high:   return Colors.orange.shade400;
      case JobPriority.normal: return Colors.green.shade400;
      case JobPriority.low:    return Colors.blue.shade300;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Text(widget.isNew ? 'Review Job' : 'Job Details'),
        backgroundColor: cs.surface,
        elevation: 0,
        actions: [
          if (_job.fromVoice)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: const Text('Voice'),
                avatar: const Icon(Icons.mic, size: 14),
                labelStyle: const TextStyle(fontSize: 11),
                visualDensity: VisualDensity.compact,
                backgroundColor: Colors.purple.shade50,
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header card
            Card(
              elevation: 0,
              color: cs.primaryContainer.withOpacity(0.3),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10, height: 10,
                          decoration: BoxDecoration(
                            color: _priorityColor(),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _job.title.isEmpty ? 'Untitled Job' : _job.title,
                            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    if (_job.location.isNotEmpty && _job.location != 'Not specified') ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 14, color: cs.outline),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(_job.location,
                                style: tt.bodySmall?.copyWith(color: cs.outline)),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        _Tag(label: _job.priority.label, color: _priorityColor().withOpacity(0.15),
                            textColor: _priorityColor()),
                        _Tag(label: _job.jobType.label, color: cs.primaryContainer),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Summary
            if (_job.summary.isNotEmpty) ...[
              _SectionHeader(icon: Icons.summarize_outlined, label: 'Summary'),
              const SizedBox(height: 8),
              Text(_job.summary, style: tt.bodyMedium?.copyWith(height: 1.6)),
              const SizedBox(height: 20),
            ],

            // Issues found
            if (_job.issuesFound.isNotEmpty) ...[
              _SectionHeader(icon: Icons.warning_amber_outlined, label: 'Issues Found'),
              const SizedBox(height: 8),
              ..._job.issuesFound.map((issue) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Container(
                        width: 7, height: 7,
                        decoration: BoxDecoration(
                          color: Colors.orange.shade400,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(issue, style: tt.bodyMedium?.copyWith(height: 1.5))),
                  ],
                ),
              )),
              const SizedBox(height: 20),
            ],

            // Recommended actions
            if (_job.recommendedActions.isNotEmpty) ...[
              _SectionHeader(icon: Icons.checklist_outlined, label: 'Recommended Actions'),
              const SizedBox(height: 8),
              ..._job.recommendedActions.asMap().entries.map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22, height: 22,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${entry.key + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(entry.value, style: tt.bodyMedium?.copyWith(height: 1.5)),
                    ),
                  ],
                ),
              )),
              const SizedBox(height: 20),
            ],

            // Follow-up message
            _SectionHeader(icon: Icons.message_outlined, label: 'Follow-up Message'),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: _regenerating
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ))
                  : Text(_job.followUpMessage, style: tt.bodyMedium?.copyWith(height: 1.6)),
            ),
            const SizedBox(height: 10),

            // Tone buttons
            Row(
              children: [
                Text('Regenerate: ', style: tt.labelSmall?.copyWith(color: cs.outline)),
                const SizedBox(width: 4),
                _ToneButton(label: 'Professional', onTap: () => _regenerateFollowUp('professional')),
                const SizedBox(width: 6),
                _ToneButton(label: 'Friendly', onTap: () => _regenerateFollowUp('friendly')),
                const SizedBox(width: 6),
                _ToneButton(label: 'Brief', onTap: () => _regenerateFollowUp('brief')),
              ],
            ),
            const SizedBox(height: 12),

            // Copy / Share
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => _copyToClipboard(_job.followUpMessage),
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy'),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _shareFollowUp,
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Share'),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.isNew
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _saving ? null : _saveJob,
                  icon: _saving
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving…' : 'Save Job'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionHeader({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: cs.primary),
        const SizedBox(width: 6),
        Text(label,
            style: tt.labelLarge?.copyWith(color: cs.primary, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  final Color? textColor;
  const _Tag({required this.label, required this.color, this.textColor});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor ?? cs.primary,
        ),
      ),
    );
  }
}

class _ToneButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _ToneButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: cs.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, color: cs.primary)),
      ),
    );
  }
}
