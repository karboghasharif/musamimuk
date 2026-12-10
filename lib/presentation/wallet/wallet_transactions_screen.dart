import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_export.dart';
import '../../data/models/wallet_models.dart';
import '../../widgets/app_bar/appbar_leading_image.dart';
import '../../widgets/app_bar/appbar_title.dart';
import '../../widgets/app_bar/custom_app_bar.dart';
import 'bloc/wallet_bloc.dart';

class WalletTransactionsScreen extends StatefulWidget {
  const WalletTransactionsScreen({super.key});

  static Widget builder(BuildContext context) {
    return const WalletTransactionsScreen();
  }

  @override
  State<WalletTransactionsScreen> createState() =>
      _WalletTransactionsScreenState();
}

class _WalletTransactionsScreenState extends State<WalletTransactionsScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<WalletBloc>().add(const WalletLoadTransactionsEvent());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final bloc = context.read<WalletBloc>();
    final state = bloc.state;
    if (!state.hasMoreTransactions || state.isLoadingMoreTransactions) return;
    if (_scrollController.position.extentAfter < 200) {
      bloc.add(
        WalletLoadTransactionsEvent(page: state.transactionsPage + 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDs.surfaceBase,
      appBar: CustomAppBar(
        leading: AppbarLeadingImage(
          imagePath: ImageConstant.imgArrowDownPrimary,
          onTap: () => NavigatorService.goBack(),
        ),
        centerTitle: true,
        title: AppbarTitle(text: 'lbl_wallet_transactions'.tr),
      ),
      body: BlocBuilder<WalletBloc, WalletState>(
        builder: (context, state) {
          if (state.isLoadingTransactions && state.transactions.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.transactions.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(AppDs.space6.h),
                child: AppText(
                  'msg_wallet_transactions_empty'.tr,
                  variant: AppTextVariant.body,
                  color: AppDs.textOnDarkSecondary,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              final bloc = context.read<WalletBloc>();
              bloc.add(const WalletLoadTransactionsEvent());
              await bloc.stream.firstWhere((s) => !s.isLoadingTransactions);
            },
            child: ListView.separated(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(
                AppDs.space4.h,
                AppDs.space4.v,
                AppDs.space4.h,
                AppDs.space8.v,
              ),
              itemCount: state.transactions.length +
                  (state.isLoadingMoreTransactions ? 1 : 0),
              separatorBuilder: (_, __) => SizedBox(height: AppDs.space2.v),
              itemBuilder: (context, index) {
                if (index >= state.transactions.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return _TxnTile(tx: state.transactions[index]);
              },
            ),
          );
        },
      ),
    );
  }
}

class _TxnTile extends StatelessWidget {
  const _TxnTile({required this.tx});

  final WalletTransaction tx;

  bool get _debit {
    if (tx.type == 'spend') return true;
    if (tx.type == 'earn' ||
        tx.type == 'purchase' ||
        tx.type == 'grant' ||
        tx.type == 'refund') {
      return false;
    }
    return tx.amount < 0;
  }

  String _title() {
    const features = <String, String>{
      'ai.openai.editor': 'lbl_wallet_ai_editor',
      'ai.openai.images': 'lbl_wallet_ai_images',
      'ai.openai.upscale': 'lbl_wallet_ai_upscale',
      'ai.openai.inpaint': 'lbl_wallet_ai_inpaint',
      'ai.gemini.editor': 'lbl_wallet_ai_gemini',
      'ai.grok.editor': 'lbl_wallet_ai_grok',
      'remove_background': 'lbl_wallet_remove_bg',
    };
    final feature = tx.feature?.trim() ?? '';
    final key = features[feature];
    if (key != null) return key.tr;
    if (tx.description.trim().isNotEmpty && !tx.description.contains('.')) {
      return tx.description.trim();
    }
    if (feature.isNotEmpty) {
      return feature.replaceAll('.', ' · ').replaceAll('_', ' ');
    }
    return tx.type;
  }

  String _when() {
    final raw = tx.createdAt?.trim() ?? '';
    if (raw.isEmpty) return '';
    final relative = formatRelativeTimestamp(raw);
    return relative.isEmpty ? raw : relative;
  }

  @override
  Widget build(BuildContext context) {
    final debit = _debit;
    final amountColor =
        debit ? const Color(0xFFF87171) : const Color(0xFF4ADE80);
    final title = _title();
    final when = _when();
    final shown = tx.amount.abs();

    return Container(
      padding: EdgeInsets.all(AppDs.space3.h),
      decoration: BoxDecoration(
        color: AppDs.surfaceRaised,
        borderRadius: BorderRadius.circular(AppDs.radiusMd.adaptSize),
      ),
      child: Row(
        children: [
          Icon(
            debit ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            color: amountColor,
            size: 22.adaptSize,
          ),
          SizedBox(width: AppDs.space3.h),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title,
                  variant: AppTextVariant.secondary,
                  color: Colors.white,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (when.isNotEmpty)
                  AppText(
                    when,
                    variant: AppTextVariant.caption,
                    color: AppDs.textOnDarkSecondary,
                  ),
              ],
            ),
          ),
          AppText(
            '${debit ? '−' : '+'}$shown',
            variant: AppTextVariant.title,
            color: amountColor,
          ),
        ],
      ),
    );
  }
}
