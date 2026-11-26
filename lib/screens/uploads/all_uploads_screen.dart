import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/upload.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../home/upload_card.dart';
import '../upload/upload_screen.dart';

class AllUploadsScreen extends StatefulWidget {
  const AllUploadsScreen({super.key, this.initial});
  final UploadStatus? initial;

  @override
  State<AllUploadsScreen> createState() => _AllUploadsScreenState();
}

class _AllUploadsScreenState extends State<AllUploadsScreen> {
  late UploadStatus? _filter = widget.initial;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.sortedUploads;
    final list = _filter == null ? all : all.where((u) => u.status == _filter).toList();
    int count(UploadStatus s) => all.where((u) => u.status == s).length;

    return Scaffold(
      appBar: AppBar(
        leading: CircleIconButton(
          icon: PhosphorIconsBold.caretLeft,
          onTap: () => Navigator.pop(context),
        ),
        title: const Text('My Uploads'),
        actions: [
          CircleIconButton(
            icon: PhosphorIconsBold.plus,
            tooltip: 'New upload',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(fullscreenDialog: true, builder: (_) => const UploadScreen()),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              children: [
                PillChip(
                  label: 'All (${all.length})',
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                for (final s in UploadStatus.values) ...[
                  const SizedBox(width: 8),
                  PillChip(
                    label: '${s.label} (${count(s)})',
                    selected: _filter == s,
                    dot: switch (s) {
                      UploadStatus.live => AppColors.primaryBright,
                      UploadStatus.draft => AppColors.textSecondary,
                      UploadStatus.paused => AppColors.warm,
                      UploadStatus.ended => AppColors.textPlaceholder,
                    },
                    onTap: () => setState(() => _filter = s),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: EmptyState(
                      icon: PhosphorIconsDuotone.filmStrip,
                      title: _filter == null ? 'No uploads yet' : 'No ${_filter!.label.toLowerCase()} uploads',
                      message: 'Uploads you create appear here with their campaign status.',
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (_, i) => UploadCard(key: ValueKey(list[i].id), upload: list[i])
                        .animate()
                        .fadeIn(delay: (i.clamp(0, 6) * 60).ms, duration: 350.ms)
                        .slideY(begin: 0.05),
                  ),
          ),
        ],
      ),
    );
  }
}
