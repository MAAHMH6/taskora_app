import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../state/theme_state.dart';
import '../state/workspace_state.dart';
import 'common.dart';

Future<void> pickAndUploadFile(
  BuildContext context, {
  String? projectId,
  String? taskId,
  String? noteId,
}) async {
  try {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.first;
    var bytes = picked.bytes;
    if (bytes == null && picked.path != null) {
      bytes = await File(picked.path!).readAsBytes();
    }
    if (bytes == null) {
      showToast('Could not read selected file', tone: 'er');
      return;
    }
    if (!context.mounted) return;
    showToast('Uploading ${picked.name}…', tone: 'info');
    await context.read<WorkspaceStore>().uploadFile(
          fileName: picked.name,
          bytes: bytes,
          projectId: projectId,
          taskId: taskId,
          noteId: noteId,
        );
    showToast('Attached ${picked.name}', tone: 'ok');
  } catch (e) {
    showToast(e.toString(), tone: 'er');
  }
}

Future<void> openAttachment(BuildContext context, WorkspaceStore ws, JsonMap att) async {
  final url = await ws.signedFileUrl(asStr(att['storage_path']));
  if (url == null) {
    showToast('Could not open file link', tone: 'er');
    return;
  }
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// Reusable attachments list + "Attach file" button for Tasks, Projects, and Notes.
class AttachmentsSection extends StatefulWidget {
  const AttachmentsSection({super.key, this.projectId, this.taskId, this.noteId});
  final String? projectId;
  final String? taskId;
  final String? noteId;

  @override
  State<AttachmentsSection> createState() => _AttachmentsSectionState();
}

class _AttachmentsSectionState extends State<AttachmentsSection> {
  bool _uploading = false;

  Future<void> _attach() async {
    setState(() => _uploading = true);
    await pickAndUploadFile(context, projectId: widget.projectId, taskId: widget.taskId, noteId: widget.noteId);
    if (mounted) setState(() => _uploading = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ws = context.watch<WorkspaceStore>();
    final items = ws.attachments.where((a) {
      if (widget.taskId != null) return a['task_id'] == widget.taskId;
      if (widget.projectId != null) return a['project_id'] == widget.projectId;
      if (widget.noteId != null) return a['note_id'] == widget.noteId;
      return false;
    }).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(
        'Attachments (${items.length})',
        action: _uploading ? 'Uploading…' : 'Attach file',
        onAction: _uploading ? null : _attach,
      ),
      const SizedBox(height: 8),
      if (items.isEmpty)
        TCard(
          color: p.s2,
          onTap: _uploading ? null : _attach,
          child: Row(children: [
            const IconTile(Icons.attach_file_rounded, size: 36),
            const SizedBox(width: 12),
            Expanded(child: Text('Tap to attach documents, PDFs, or images', style: TText.sm(p))),
          ]),
        )
      else
        ListCard(children: [
          for (final a in items)
            ListRow(
              icon: Icons.insert_drive_file_outlined,
              title: asStr(a['file_name'], 'Attachment'),
              subtitle: '${(asInt(a['size_bytes']) / 1024).toStringAsFixed(1)} KB',
              trailing: IconButton(
                icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.mu),
                onPressed: () => ws.deleteAttachment(a),
              ),
              onTap: () => openAttachment(context, ws, a),
            ),
        ]),
    ]);
  }
}
