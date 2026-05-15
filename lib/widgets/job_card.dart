import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/job.dart';

class JobCard extends StatelessWidget {
  final Job job;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    this.onDelete,
  });

  Color _priorityColor(BuildContext ctx) {
    switch (job.priority) {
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
    final dateStr = DateFormat('MMM d, y').format(job.createdAt);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Priority indicator
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _priorityColor(context),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      job.title.isEmpty ? 'Untitled Job' : job.title,
                      style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onDelete != null)
                    GestureDetector(
                      onTap: onDelete,
                      child: Icon(Icons.close, size: 16, color: cs.outline),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (job.location.isNotEmpty && job.location != 'Not specified')
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 13, color: cs.outline),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          job.location,
                          style: tt.bodySmall?.copyWith(color: cs.outline),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              if (job.summary.isNotEmpty)
                Text(
                  job.summary,
                  style: tt.bodySmall?.copyWith(color: cs.onSurface.withOpacity(0.7)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _Chip(label: job.jobType.label, icon: _typeIcon(job.jobType)),
                  const SizedBox(width: 6),
                  if (job.fromVoice)
                    _Chip(label: 'Voice', icon: Icons.mic, color: Colors.purple.shade100),
                  const Spacer(),
                  Text(
                    dateStr,
                    style: tt.labelSmall?.copyWith(color: cs.outline),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _typeIcon(JobType t) {
    switch (t) {
      case JobType.inspection:    return Icons.search;
      case JobType.repair:        return Icons.build;
      case JobType.installation:  return Icons.add_circle_outline;
      case JobType.maintenance:   return Icons.handyman;
      case JobType.estimate:      return Icons.calculate_outlined;
      case JobType.other:         return Icons.work_outline;
    }
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? color;
  const _Chip({required this.label, required this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color ?? cs.primaryContainer.withOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: cs.primary),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(fontSize: 10, color: cs.primary, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
