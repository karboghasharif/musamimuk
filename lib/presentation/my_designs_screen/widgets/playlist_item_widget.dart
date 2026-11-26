import 'dart:async';

import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

import '../../../core/app_export.dart';
import '../../../core/utils/app_toast.dart';
import '../../../core/utils/open_design_redesign.dart';
import '../../../data/models/musami_document.dart';
import '../bloc/screen_18_my_designs_bloc.dart';
import '../models/playlist_item_model.dart';
import 'design_folder_bar.dart';

class PlaylistItemWidget extends StatelessWidget {
  PlaylistItemWidget(
    this.playlistItemModelObj, {
    super.key,
    this.isDeleting = false,
  });
  final PlaylistItemModel playlistItemModelObj;
  final bool isDeleting;

  void _openPreview(BuildContext context) {
    if (playlistItemModelObj.isLocal) {
      _openLocalDesign(context);
      return;
    }
    final designId = int.tryParse((playlistItemModelObj.id ?? '').trim());
    // Own cloud designs open the editor directly (S10-03) — preview sheets
    // with empty thumbs previously made taps look like a no-op.
    if (designId == null || designId <= 0) {
      showAppToast(
        'msg_redesign_load_failed'.tr,
        type: ToastificationType.error,
      );
      return;
    }
    unawaited(
      openDesignForRedesign(
        context,
        designId: designId,
        cloneBeforeOpening: false,
      ),
    );
  }

  Future<void> _openLocalDesign(BuildContext context) async {
    final history = playlistItemModelObj.designDataRaw?.trim() ?? '';
    if (history.isEmpty) {
      showAppToast(
        'msg_local_design_open_failed'.tr,
        type: ToastificationType.error,
      );
      return;
    }
    // Multipage envelope → active page size; legacy → stored draft size.
    final envelope = tryParseMusamiDocument(history);
    final w = envelope?.activePage.width ??
        (playlistItemModelObj.width ?? 1080).toDouble();
    final h = envelope?.activePage.height ??
        (playlistItemModelObj.height ?? 1080).toDouble();
    await NavigatorService.pushNamed(
      AppRoutes.screen3AddNewScreen,
      arguments: <String, dynamic>{
        'width': w,
        'height': h,
        'unit': 'px',
        'presetName': playlistItemModelObj.text1?.trim().isNotEmpty == true
            ? playlistItemModelObj.text1!.trim()
            : 'lbl_local_designs'.tr,
        'designHistoryJson': history,
        'localDesignId': playlistItemModelObj.id,
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    if (playlistItemModelObj.isLocal) {
      final id = (playlistItemModelObj.id ?? '').trim();
      if (id.isEmpty) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: Text('msg_delete_design_title'.tr),
            content: Text('msg_delete_local_design_warning'.tr),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('lbl_cancel'.tr),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(ctx).colorScheme.error,
                ),
                child: Text('lbl_delete'.tr),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !context.mounted) return;
      context.read<Screen18MyDesignsBloc>().add(
            Screen18MyDesignsDeleteLocalEvent(id),
          );
      return;
    }
    final designId = int.tryParse((playlistItemModelObj.id ?? '').trim());
    if (designId == null) {
      showAppToast(
        'msg_design_delete_failed'.tr,
        type: ToastificationType.error,
      );
      return;
    }

    final name = (playlistItemModelObj.text1 ?? '').trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('msg_delete_design_title'.tr),
          content: Text(
            name.isEmpty
                ? 'msg_delete_design_warning'.tr
                : 'msg_delete_design_warning_named'.tr.replaceAll(
                    '{name}',
                    name,
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('lbl_cancel'.tr),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(ctx).colorScheme.error,
              ),
              child: Text('lbl_delete'.tr),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    context.read<Screen18MyDesignsBloc>().add(
          Screen18MyDesignsDeleteEvent(designId),
        );
  }

  @override
  Widget build(BuildContext context) {
    final canDelete = playlistItemModelObj.isLocal
        ? (playlistItemModelObj.id ?? '').trim().isNotEmpty
        : int.tryParse((playlistItemModelObj.id ?? '').trim()) != null;

    return SizedBox(
      width: 115.h,
      height: 149.v,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.max,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isDeleting ? null : () => _openPreview(context),
              onLongPress: (!canDelete || isDeleting)
                  ? null
                  : () => _confirmDelete(context),
              borderRadius: BorderRadius.circular(12.h),
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  Opacity(
                    opacity: isDeleting ? 0.45 : 1,
                    child: CustomImageView(
                      imagePath: playlistItemModelObj.image,
                      height: 106.v,
                      width: 115.h,
                      radius: BorderRadius.circular(12.h),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(4.adaptSize),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if ((playlistItemModelObj.visibility ?? '')
                                .toLowerCase()
                                .trim() ==
                            'pending_review')
                          Padding(
                            padding: EdgeInsets.only(right: 4.h),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius:
                                    BorderRadius.circular(6.adaptSize),
                              ),
                              child: Icon(
                                Icons.hourglass_top_rounded,
                                size: 16.adaptSize,
                                color: Colors.white,
                              ),
                            ),
                          )
                        else if (playlistItemModelObj.isPrivate)
                          Padding(
                            padding: EdgeInsets.only(right: 4.h),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius:
                                    BorderRadius.circular(6.adaptSize),
                              ),
                              child: Icon(
                                Icons.lock_outline,
                                size: 16.adaptSize,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        if (canDelete)
                          Material(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6.adaptSize),
                            child: PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              tooltip: 'lbl_more'.tr,
                              enabled: !isDeleting,
                              onSelected: (value) {
                                if (value == 'delete') {
                                  _confirmDelete(context);
                                } else if (value == 'move') {
                                  final id =
                                      (playlistItemModelObj.id ?? '').trim();
                                  if (id.isEmpty) return;
                                  showMoveDesignFolderSheet(
                                    context: context,
                                    designId: id,
                                    isLocal: playlistItemModelObj.isLocal,
                                    currentFolderId:
                                        playlistItemModelObj.folderId,
                                  );
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'move',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.drive_file_move_outline,
                                        size: 18.adaptSize,
                                      ),
                                      SizedBox(width: 8.h),
                                      Text('lbl_folder_move_to'.tr),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        size: 18.adaptSize,
                                        color: theme.colorScheme.error,
                                      ),
                                      SizedBox(width: 8.h),
                                      Text(
                                        'lbl_delete'.tr,
                                        style: TextStyle(
                                          color: theme.colorScheme.error,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              child: SizedBox(
                                width: 24.adaptSize,
                                height: 24.adaptSize,
                                child: isDeleting
                                    ? Padding(
                                        padding: EdgeInsets.all(4.adaptSize),
                                        child: const CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        Icons.more_vert,
                                        size: 16.adaptSize,
                                        color: Colors.white,
                                      ),
                              ),
                            ),
                          )
                        else
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(6.adaptSize),
                            ),
                            child: Icon(
                              Icons.zoom_in_rounded,
                              size: 16.adaptSize,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 6.v),
          Expanded(
            child: InkWell(
              onTap: isDeleting ? null : () => _openPreview(context),
              child: Padding(
                padding: EdgeInsets.only(left: 8.h, right: 4.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(
                      playlistItemModelObj.text1 ?? '',
                      style: CustomTextStyles.bodySmall12,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.v),
                    Opacity(
                      opacity: 0.7,
                      child: Text(
                        playlistItemModelObj.text2 ?? '',
                        style: CustomTextStyles.bodySmallOnPrimaryContainer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
