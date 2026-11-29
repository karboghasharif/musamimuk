import 'dart:async';

import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

import '../../core/app_export.dart';
import '../../core/utils/app_toast.dart';
import '../../data/models/print_models.dart';
import '../../data/repositories/print_repository.dart';
import '../subscription/push_auth_sync.dart';
import 'print_earnings_card.dart';
import 'print_review_sheet.dart';
import 'print_mode_switch.dart';
import 'print_live.dart';
import 'print_kyc_wizard.dart';
import 'print_location_picker.dart';
import 'print_rider_ui.dart';
import 'print_ui.dart';

class PrintRiderHomeScreen extends StatefulWidget {
  const PrintRiderHomeScreen({super.key});

  static Widget builder(BuildContext context) => const PrintRiderHomeScreen();

  @override
  State<PrintRiderHomeScreen> createState() => _PrintRiderHomeScreenState();
}

class _PrintRiderHomeScreenState extends State<PrintRiderHomeScreen> {
  final _repo = PrintRepository();
  PrintRiderProfile? _rider;
  List<PrintDeliveryInfo> _jobs = const [];
  List<PrintReview> _reviews = const [];
  bool _loading = true;
  bool _togglingOnline = false;
  int _section = 0;
  Timer? _poll;
  Timer? _locationPing;
  VoidCallback? _stopLive;
  VoidCallback? _releaseSession;
  bool _reviewPrompted = false;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 8), (_) => _softReload());
    _releaseSession = PrintLive.instance.holdSession();
    _stopLive = PrintLive.instance.listen(_softReload);
    unawaited(syncPushTokenAfterAuth());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _locationPing?.cancel();
    _stopLive?.call();
    _releaseSession?.call();
    super.dispose();
  }

  Future<void> _softReload() async {
    if (!mounted || _loading) return;
    final rider = _rider;
    if (rider == null || !rider.isApproved) {
      await _load();
      return;
    }
    final jobsResult = await _repo.riderJobs();
    if (!mounted || jobsResult is! PrintSuccess<List<PrintDeliveryInfo>>) {
      return;
    }
    final next = jobsResult.data;
    final known = _jobs.map((job) => job.id).toSet();
    PrintDeliveryInfo? fresh;
    for (final job in next) {
      if (!known.contains(job.id)) {
        fresh = job;
        break;
      }
    }
    PrintDeliveryInfo? statusChanged;
    final prevStatus = {
      for (final job in _jobs) job.id: job.status,
    };
    for (final job in next) {
      final before = prevStatus[job.id];
      if (before != null && before != job.status) {
        statusChanged = job;
        break;
      }
    }
    setState(() => _jobs = next);
    if (fresh != null) {
      final label = fresh.shopName ?? fresh.pickupCode ?? '#${fresh.id}';
      showAppToast(
        '${'lbl_print_new_request'.tr} · $label',
        type: ToastificationType.info,
        autoCloseDuration: const Duration(seconds: 6),
      );
    } else if (statusChanged != null) {
      final label =
          statusChanged.shopName ?? statusChanged.pickupCode ?? '#${statusChanged.id}';
      showAppToast(
        '$label · ${statusChanged.status}',
        type: ToastificationType.info,
        autoCloseDuration: const Duration(seconds: 4),
      );
    }
  }

  void _syncLocationPing(bool online) {
    _locationPing?.cancel();
    _locationPing = null;
    if (!online) return;
    _locationPing = Timer.periodic(const Duration(seconds: 60), (_) async {
      final fix = await printAcquireGps();
      if (fix == null || !mounted) return;
      await _repo.setRiderOnline(online: true, lat: fix.lat, lng: fix.lng);
    });
  }

  Future<void> _load() async {
    final riderResult = await _repo.myRider();
    if (!mounted) return;
    if (riderResult is PrintFailure<PrintRiderProfile?>) {
      // Keep any cached rider UI; do not send the user to register on a blip.
      setState(() => _loading = false);
      return;
    }
    final rider = (riderResult as PrintSuccess<PrintRiderProfile?>).data;
    if (rider == null) {
      await PrefUtils().setHasPrintRiderProfile(false);
      if (!mounted) return;
      NavigatorService.pushReplacementNamed(AppRoutes.printRiderRegisterScreen);
      return;
    }
    await PrefUtils().setHasPrintRiderProfile(true);
    var jobs = const <PrintDeliveryInfo>[];
    if (rider.isApproved) {
      final jobsResult = await _repo.riderJobs();
      if (jobsResult is PrintSuccess<List<PrintDeliveryInfo>>) {
        jobs = jobsResult.data;
      }
    }
    List<PrintReview> reviews = const [];
    final reviewResult = await _repo.riderReviews(rider.id);
    if (reviewResult is PrintSuccess<List<PrintReview>>) {
      reviews = reviewResult.data;
    }
    if (!mounted) return;
    setState(() {
      _rider = rider;
      _jobs = jobs;
      _reviews = reviews;
      _loading = false;
    });
    _syncLocationPing(rider.online);
    await _promptReviews(jobs);
  }

  Future<void> _promptReviews(List<PrintDeliveryInfo> jobs) async {
    if (_reviewPrompted || !mounted) return;
    PrintDeliveryInfo? delivered;
    for (final job in jobs) {
      if (job.status == 'delivered' && (job.orderId ?? 0) > 0) {
        delivered = job;
        break;
      }
    }
    if (delivered?.orderId == null) return;
    final order = await _repo.order(delivered!.orderId!);
    if (!mounted || order is! PrintSuccess<PrintOrder>) return;
    if (!order.data.pendingReviews.any((review) => !review.submitted)) return;
    _reviewPrompted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      promptPendingPrintReviews(context: context, order: order.data);
    });
  }

  Future<void> _toggleOnline(bool online) async {
    if (_togglingOnline) return;
    setState(() => _togglingOnline = true);
    double? lat;
    double? lng;
    if (online) {
      final fix = await printAcquireGps();
      if (fix == null) {
        if (mounted) setState(() => _togglingOnline = false);
        return;
      }
      lat = fix.lat;
      lng = fix.lng;
    }
    final result = await _repo.setRiderOnline(
      online: online,
      lat: lat,
      lng: lng,
    );
    if (!mounted) return;
    setState(() => _togglingOnline = false);
    if (result is PrintFailure<PrintRiderProfile>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    final rider = (result as PrintSuccess<PrintRiderProfile>).data;
    setState(() => _rider = rider);
    _syncLocationPing(rider.online);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return PrintScaffold(
        title: 'lbl_print_rider_mode'.tr,
        showBack: false,
        actions: const [
          PrintExitToDesignerButton(compact: true),
          PrintModeButton(),
        ],
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final rider = _rider;
    if (rider == null || !rider.isApproved) {
      return PrintScaffold(
        title: 'lbl_print_rider_mode'.tr,
        showBack: false,
        actions: const [
          PrintExitToDesignerButton(compact: true),
          PrintModeButton(),
        ],
        body: Stack(
          fit: StackFit.expand,
          children: [
            const AppAtelierAtmosphere(),
            ListView(
              padding: EdgeInsets.fromLTRB(
                AppDs.space5.h,
                AppDs.space4.v,
                AppDs.space5.h,
                AppDs.space8.v,
              ),
              children: [
                if (rider == null) ...[
                  Padding(
                    padding: EdgeInsets.only(top: AppDs.space8.v),
                    child: AppText(
                      PrefUtils().hasPrintRiderProfile() ||
                              PrefUtils().getWorkMode() ==
                                  PrefUtils.workModeRider
                          ? 'msg_error_network'.tr
                          : 'msg_print_register_rider'.tr,
                      variant: AppTextVariant.secondary,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (PrefUtils().hasPrintRiderProfile() ||
                      PrefUtils().getWorkMode() == PrefUtils.workModeRider) ...[
                    SizedBox(height: AppDs.space4.v),
                    AppPrimaryButton(
                      label: 'lbl_retry'.tr,
                      onPressed: _load,
                    ),
                  ],
                ] else ...[
                  PrintKycStatusBanner(
                    status: rider.status,
                    reviewNote: rider.reviewNote,
                    onFixDocs: () => _uploadDocsSheet(rider),
                    onEdit: () => _editProfileSheet(rider),
                  ),
                  PrintDocumentList(documents: rider.documents),
                ],
                SizedBox(height: AppDs.space5.v),
                const PrintExitToDesignerButton(),
              ],
            ),
          ],
        ),
      );
    }
    final activeRuns =
        _jobs.where(riderJobIsActive).toList(growable: false);
    final openCalls = _jobs
        .where((job) => job.status == 'requested')
        .toList(growable: false);
    final openCount = openCalls.length;

    return PrintScaffold(
      title: rider.name,
      showBack: false,
      actions: const [
        PrintExitToDesignerButton(compact: true),
        PrintModeButton(),
      ],
      bottom: NavigationBar(
        backgroundColor: AppDs.surfaceRaised,
        indicatorColor: AppDs.printGold.withValues(alpha: 0.25),
        selectedIndex: _section,
        onDestinationSelected: (index) => setState(() => _section = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: 'lbl_home'.tr,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: openCount > 0,
              label: Text('$openCount'),
              child: const Icon(Icons.local_shipping_outlined),
            ),
            label: 'lbl_print_jobs'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.wifi_tethering),
            label: 'lbl_print_online'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.payments_outlined),
            label: 'lbl_print_earnings'.tr,
          ),
          NavigationDestination(
            icon: const Icon(Icons.badge_outlined),
            label: 'lbl_print_profile'.tr,
          ),
        ],
      ),
      body: RefreshIndicator(
          color: AppDs.printGold,
          onRefresh: _load,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppDs.space4.h,
              AppDs.space3.v,
              AppDs.space4.h,
              AppDs.space8.v,
            ),
            children: [
              if (_section == 0) ...[
                RiderSignalStrip(
                  online: rider.online,
                  busy: _togglingOnline,
                  onChanged: _togglingOnline ? null : _toggleOnline,
                  name: rider.name,
                  plate: rider.plate,
                  district: rider.district,
                ),
                SizedBox(height: AppDs.space4.v),
                RiderStatLane(
                  jobs: _jobs.length,
                  rating: rider.rating,
                  completed: rider.completedDeliveries,
                ),
                SizedBox(height: AppDs.space5.v),
                if (activeRuns.isNotEmpty) ...[
                  RiderSectionLabel('lbl_print_rider_active_run'.tr),
                  SizedBox(height: AppDs.space2.v),
                  ...activeRuns.map(
                    (job) => Padding(
                      padding: EdgeInsets.only(bottom: AppDs.space3.v),
                      child: _RiderJobCard(
                        job: job,
                        onChanged: _load,
                        variant: _RiderJobVariant.runBoard,
                      ),
                    ),
                  ),
                ] else if (openCalls.isNotEmpty) ...[
                  RiderSectionLabel('lbl_print_rider_open_calls'.tr),
                  SizedBox(height: AppDs.space2.v),
                  ...openCalls.take(3).map(
                    (job) => Padding(
                      padding: EdgeInsets.only(bottom: AppDs.space2.v),
                      child: _RiderJobCard(
                        job: job,
                        onChanged: _load,
                        variant: _RiderJobVariant.slip,
                      ),
                    ),
                  ),
                  if (openCalls.length > 3)
                    TextButton(
                      onPressed: () => setState(() => _section = 1),
                      child: Text(
                        'lbl_print_jobs'.tr,
                        style: TextStyle(
                          color: AppDs.atelierBrass,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ] else
                  RiderEmptyLane(
                    online: rider.online,
                    onGoOnline: rider.online || _togglingOnline
                        ? null
                        : () => _toggleOnline(true),
                  ),
                if (_reviews.isNotEmpty) ...[
                  SizedBox(height: AppDs.space5.v),
                  RiderSectionLabel('lbl_print_verified_reviews'.tr),
                  SizedBox(height: AppDs.space2.v),
                  PrintVerifiedReviewList(reviews: _reviews),
                ],
              ],
              if (_section == 1) ...[
                if (_jobs.isEmpty)
                  RiderEmptyLane(
                    online: rider.online,
                    onGoOnline: rider.online || _togglingOnline
                        ? null
                        : () => _toggleOnline(true),
                  )
                else ...[
                  if (activeRuns.isNotEmpty) ...[
                    RiderSectionLabel('lbl_print_rider_active_run'.tr),
                    SizedBox(height: AppDs.space2.v),
                    ...activeRuns.map(
                      (job) => Padding(
                        padding: EdgeInsets.only(bottom: AppDs.space3.v),
                        child: _RiderJobCard(
                          job: job,
                          onChanged: _load,
                          variant: _RiderJobVariant.runBoard,
                        ),
                      ),
                    ),
                  ],
                  if (openCalls.isNotEmpty) ...[
                    RiderSectionLabel('lbl_print_rider_open_calls'.tr),
                    SizedBox(height: AppDs.space2.v),
                    ...openCalls.map(
                      (job) => Padding(
                        padding: EdgeInsets.only(bottom: AppDs.space2.v),
                        child: _RiderJobCard(
                          job: job,
                          onChanged: _load,
                          variant: _RiderJobVariant.slip,
                        ),
                      ),
                    ),
                  ],
                  ..._jobs
                      .where(
                        (job) =>
                            !riderJobIsActive(job) && job.status != 'requested',
                      )
                      .map(
                        (job) => Padding(
                          padding: EdgeInsets.only(bottom: AppDs.space2.v),
                          child: _RiderJobCard(
                            job: job,
                            onChanged: _load,
                            variant: _RiderJobVariant.slip,
                          ),
                        ),
                      ),
                ],
              ],
              if (_section == 2) ...[
                RiderSignalStrip(
                  online: rider.online,
                  busy: _togglingOnline,
                  onChanged: _togglingOnline ? null : _toggleOnline,
                  name: rider.name,
                  plate: rider.plate,
                  district: rider.district,
                ),
                SizedBox(height: AppDs.space4.v),
                Text(
                  rider.online
                      ? 'msg_print_online_active_hint'.tr
                      : 'msg_print_online_idle_hint'.tr,
                  style: AppTypography.secondary(Theme.of(context)).copyWith(
                    color: AppDs.textOnDarkSecondary,
                    height: 1.4,
                  ),
                ),
                if (rider.areas.isNotEmpty) ...[
                  SizedBox(height: AppDs.space4.v),
                  RiderSectionLabel('lbl_print_service_areas'.tr),
                  SizedBox(height: AppDs.space2.v),
                  Wrap(
                    spacing: AppDs.space2.h,
                    runSpacing: AppDs.space2.v,
                    children: rider.areas
                        .map(
                          (area) => Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppDs.space3.h,
                              vertical: AppDs.space1.v,
                            ),
                            decoration: BoxDecoration(
                              color: RiderDs.panel,
                              borderRadius:
                                  BorderRadius.circular(AppDs.radiusSm),
                              border: Border.all(
                                color: RiderDs.accent.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              area,
                              style: AppTypography.caption(
                                Theme.of(context),
                              ).copyWith(
                                color: RiderDs.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
              if (_section == 3) const PrintEarningsCard(kind: 'rider'),
              if (_section == 4) ...[
                if (rider.needsKycAction)
                  PrintKycStatusBanner(
                    status: rider.status,
                    reviewNote: rider.reviewNote,
                    onFixDocs: () => _uploadDocsSheet(rider),
                    onEdit: () => _editProfileSheet(rider),
                  ),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(AppDs.space4.h),
                  decoration: BoxDecoration(
                    color: RiderDs.panel,
                    borderRadius: BorderRadius.circular(AppDs.radiusMd),
                    border: Border.all(color: AppDs.atelierHairline(0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.two_wheeler_outlined,
                            color: RiderDs.accent,
                            size: 22.adaptSize,
                          ),
                          SizedBox(width: AppDs.space2.h),
                          Expanded(
                            child: Text(
                              rider.name,
                              style: AppTypography.body(Theme.of(context))
                                  .copyWith(
                                color: AppDs.textOnDarkPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 18.fSize,
                              ),
                            ),
                          ),
                          if ((rider.levelLabel ?? '').isNotEmpty)
                            PrintLevelBadge(
                              label: rider.levelLabel,
                              labelAr: rider.levelLabelAr,
                            ),
                        ],
                      ),
                      SizedBox(height: AppDs.space3.v),
                      PrintLevelRail(progress: rider.levelProgress),
                    ],
                  ),
                ),
                SizedBox(height: AppDs.space3.v),
                _RiderFact('lbl_print_phone'.tr, rider.phone),
                if (rider.nationalId != null)
                  _RiderFact('lbl_print_national_id'.tr, rider.nationalId!),
                if (rider.vehicle != null)
                  _RiderFact('lbl_print_vehicle'.tr, rider.vehicle!),
                if (rider.plate != null)
                  _RiderFact('lbl_print_plate'.tr, rider.plate!),
                if (rider.iban != null)
                  _RiderFact('lbl_print_iban'.tr, rider.iban!),
                if (rider.district != null)
                  _RiderFact('lbl_print_district'.tr, rider.district!),
                SizedBox(height: AppDs.space3.v),
                PrintDocumentList(documents: rider.documents),
                SizedBox(height: AppDs.space4.v),
                PrintGoldButton(
                  label: 'lbl_print_edit_profile'.tr,
                  onPressed: () => _editProfileSheet(rider),
                ),
                SizedBox(height: AppDs.space2.v),
                PrintGhostButton(
                  label: 'lbl_print_upload_docs'.tr,
                  icon: Icons.upload_file_outlined,
                  onPressed: () => _uploadDocsSheet(rider),
                ),
                SizedBox(height: AppDs.space3.v),
                const PrintExitToDesignerButton(),
              ],
            ],
          ),
        ),
    );
  }

  Future<void> _editProfileSheet(PrintRiderProfile rider) async {
    final name = TextEditingController(text: rider.name);
    final phone = TextEditingController(text: rider.phone);
    final vehicle = TextEditingController(text: rider.vehicle ?? '');
    final plate = TextEditingController(text: rider.plate ?? '');
    final iban = TextEditingController(text: rider.iban ?? '');
    final district = TextEditingController(text: rider.district ?? '');
    final lat = TextEditingController(text: rider.lat?.toString() ?? '');
    final lng = TextEditingController(text: rider.lng?.toString() ?? '');
    var saving = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppDs.surfaceRaised,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16.h,
                right: 16.h,
                top: 16.v,
                bottom: MediaQuery.viewInsetsOf(ctx).bottom + 16.v,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'lbl_print_edit_profile'.tr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                    SizedBox(height: 12.v),
                    PrintKycTextField(controller: name, label: 'lbl_print_owner_name'.tr),
                    PrintKycTextField(controller: phone, label: 'lbl_print_phone'.tr),
                    PrintKycTextField(controller: vehicle, label: 'lbl_print_vehicle'.tr),
                    PrintKycTextField(controller: plate, label: 'lbl_print_plate'.tr),
                    PrintKycTextField(controller: iban, label: 'lbl_print_iban'.tr),
                    PrintKycTextField(controller: district, label: 'lbl_print_district'.tr),
                    PrintKycTextField(controller: lat, label: 'lbl_print_lat'.tr),
                    PrintKycTextField(controller: lng, label: 'lbl_print_lng'.tr),
                    PrintGoldButton(
                      label: 'lbl_print_save'.tr,
                      loading: saving,
                      onPressed: () async {
                        setModal(() => saving = true);
                        final result = await _repo.updateRider({
                          'name': name.text.trim(),
                          'phone': phone.text.trim(),
                          'vehicle': vehicle.text.trim(),
                          'plate': plate.text.trim(),
                          'iban': iban.text.trim(),
                          'district': district.text.trim(),
                          if (double.tryParse(lat.text.trim()) != null)
                            'lat': double.parse(lat.text.trim()),
                          if (double.tryParse(lng.text.trim()) != null)
                            'lng': double.parse(lng.text.trim()),
                        });
                        if (!mounted) return;
                        setModal(() => saving = false);
                        if (result is PrintFailure<PrintRiderProfile>) {
                          showAppToast(result.message, type: ToastificationType.error);
                          return;
                        }
                        showAppToast('msg_print_profile_saved'.tr, type: ToastificationType.success);
                        Navigator.pop(ctx);
                        _load();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    name.dispose();
    phone.dispose();
    vehicle.dispose();
    plate.dispose();
    iban.dispose();
    district.dispose();
    lat.dispose();
    lng.dispose();
  }

  Future<void> _uploadDocsSheet(PrintRiderProfile rider) async {
    final picked = <String, PrintPickedDoc?>{
      for (final k in [
        ...PrintKyc.riderRequiredKinds,
        ...PrintKyc.riderOptionalKinds,
      ])
        k: null,
    };
    var saving = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppDs.atelierInk,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppDs.space4.h,
                right: AppDs.space4.h,
                top: AppDs.space4.v,
                bottom: MediaQuery.viewInsetsOf(ctx).bottom + AppDs.space4.v,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText(
                      'lbl_print_upload_docs'.tr,
                      variant: AppTextVariant.heading,
                    ),
                    SizedBox(height: AppDs.space3.v),
                    PrintKycDocSection(
                      requiredKinds: PrintKyc.riderRequiredKinds,
                      optionalKinds: PrintKyc.riderOptionalKinds,
                      docs: picked,
                      onPick: (kind) async {
                        final doc = await pickPrintKycFile(kind);
                        if (doc != null) setModal(() => picked[kind] = doc);
                      },
                      onClear: (kind) => setModal(() => picked[kind] = null),
                    ),
                    SizedBox(height: AppDs.space3.v),
                    AppPrimaryButton(
                      label: 'lbl_print_submit'.tr,
                      isLoading: saving,
                      onPressed: () async {
                        final docs =
                            picked.values.whereType<PrintPickedDoc>().toList();
                        if (docs.isEmpty) {
                          showAppToast(
                            'msg_print_docs_required'.tr,
                            type: ToastificationType.error,
                          );
                          return;
                        }
                        setModal(() => saving = true);
                        final result = await _repo.uploadRiderDocuments(docs);
                        if (!mounted) return;
                        setModal(() => saving = false);
                        if (result is PrintFailure<PrintRiderProfile>) {
                          showAppToast(
                            result.message,
                            type: ToastificationType.error,
                          );
                          return;
                        }
                        showAppToast(
                          'msg_print_docs_uploaded'.tr,
                          type: ToastificationType.success,
                        );
                        Navigator.pop(ctx);
                        _load();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

typedef _RiderFact = PrintKycFactRow;

class PrintRiderRegisterScreen extends StatefulWidget {
  const PrintRiderRegisterScreen({super.key});

  static Widget builder(BuildContext context) =>
      const PrintRiderRegisterScreen();

  @override
  State<PrintRiderRegisterScreen> createState() =>
      _PrintRiderRegisterScreenState();
}

class _PrintRiderRegisterScreenState extends State<PrintRiderRegisterScreen> {
  static const _totalSteps = 5;

  final _repo = PrintRepository();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _nationalId = TextEditingController();
  final _vehicle = TextEditingController();
  final _plate = TextEditingController();
  final _iban = TextEditingController();
  final _district = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final Set<String> _areas = {};
  List<PrintDeliveryArea> _areaChoices = const [];
  bool _areasLoading = true;
  final Map<String, PrintPickedDoc?> _docs = {
    for (final k in [
      ...PrintKyc.riderRequiredKinds,
      ...PrintKyc.riderOptionalKinds,
    ])
      k: null,
  };
  int _step = 1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadAreas();
  }

  Future<void> _loadAreas() async {
    setState(() => _areasLoading = true);
    final result = await _repo.deliveryAreas();
    if (!mounted) return;
    final list = result is PrintSuccess<List<PrintDeliveryArea>>
        ? result.data
        : PrintDeliveryArea.seededDefaults;
    final choices =
        list.isNotEmpty ? list : PrintDeliveryArea.seededDefaults;
    setState(() {
      _areaChoices = choices;
      // Global coverage: riders serve every delivery fee-band.
      _areas
        ..clear()
        ..addAll(choices.map((a) => a.code));
      _areasLoading = false;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _nationalId.dispose();
    _vehicle.dispose();
    _plate.dispose();
    _iban.dispose();
    _district.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  bool _validateStep() {
    if (_step == 2) {
      if (!(_formKey.currentState?.validate() ?? false)) return false;
      if (_areas.isEmpty && _areaChoices.isNotEmpty) {
        _areas.addAll(_areaChoices.map((a) => a.code));
      }
      return true;
    }
    if (_step == 4) {
      for (final kind in PrintKyc.riderRequiredKinds) {
        if (_docs[kind] == null) {
          showAppToast('msg_print_docs_required'.tr, type: ToastificationType.error);
          return false;
        }
      }
      return true;
    }
    return _formKey.currentState?.validate() ?? false;
  }

  Future<void> _next() async {
    if (!_validateStep()) return;
    if (_step == 3) {
      await fillDebugLocationIfEmpty(lat: _lat, lng: _lng);
      if (_lat.text.trim().isEmpty || _lng.text.trim().isEmpty) {
        showAppToast('msg_print_location_required'.tr, type: ToastificationType.error);
        return;
      }
    }
    if (_step < _totalSteps) {
      setState(() => _step++);
      return;
    }
    await _submit();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final coverageAreas = _areas.isNotEmpty
        ? _areas.toList()
        : _areaChoices.map((a) => a.code).toList();
    setState(() => _saving = true);
    final result = await _repo.registerRider(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      nationalId:
          _nationalId.text.trim().isEmpty ? null : _nationalId.text.trim(),
      vehicle: _vehicle.text.trim().isEmpty ? null : _vehicle.text.trim(),
      plate: _plate.text.trim().isEmpty ? null : _plate.text.trim(),
      iban: _iban.text.trim().isEmpty ? null : _iban.text.trim(),
      district: _district.text.trim().isEmpty ? null : _district.text.trim(),
      lat: double.tryParse(_lat.text.trim()),
      lng: double.tryParse(_lng.text.trim()),
      areas: coverageAreas,
      documents: _docs.values.whereType<PrintPickedDoc>().toList(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result is PrintFailure<PrintRiderProfile>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    showAppToast('msg_print_kyc_submitted'.tr, type: ToastificationType.success);
    await applyWorkMode(PrefUtils.workModeRider);
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'lbl_print_step_identity'.tr,
      'lbl_print_step_vehicle'.tr,
      'lbl_print_step_payout'.tr,
      'lbl_print_step_documents'.tr,
      'lbl_print_step_review'.tr,
    ];
    return PrintScaffold(
      title: 'lbl_print_register_rider'.tr,
      showBack: false,
      actions: const [
        PrintExitToDesignerButton(compact: true),
        PrintModeButton(),
      ],
      bottom: PrintKycNavBar(
        canGoBack: _step > 1,
        primaryLabel: _step == _totalSteps
            ? 'lbl_print_submit'.tr
            : 'lbl_print_next'.tr,
        loading: _saving,
        onBack: () => setState(() => _step--),
        onPrimary: _next,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            AppDs.space5.h,
            AppDs.space4.v,
            AppDs.space5.h,
            AppDs.space4.v,
          ),
          children: [
            PrintKycStepHeader(
              step: _step,
              total: _totalSteps,
              title: titles[_step - 1],
              subtitle: _step == _totalSteps
                  ? 'msg_print_review_header'.tr
                  : 'msg_print_kyc_step_hint'.tr,
              stepLabels: const ['1', '2', '3', '4', '5'],
            ),
            if (_step == 1) ...[
              PrintKycTextField(
                controller: _name,
                label: 'lbl_print_owner_name'.tr,
                prefixIcon: Icons.person_outline_rounded,
                validator: requiredText,
              ),
              PrintKycTextField(
                controller: _phone,
                label: 'lbl_print_phone'.tr,
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: requiredText,
              ),
              PrintKycTextField(
                controller: _nationalId,
                label: 'lbl_print_national_id'.tr,
                prefixIcon: Icons.badge_outlined,
                validator: requiredText,
              ),
            ],
            if (_step == 2) ...[
              PrintKycTextField(
                controller: _vehicle,
                label: 'lbl_print_vehicle'.tr,
                prefixIcon: Icons.two_wheeler_outlined,
                validator: requiredText,
              ),
              PrintKycTextField(
                controller: _plate,
                label: 'lbl_print_plate'.tr,
                prefixIcon: Icons.pin_outlined,
                validator: requiredText,
              ),
              PrintKycTextField(
                controller: _district,
                label: 'lbl_print_district'.tr,
                prefixIcon: Icons.map_outlined,
                validator: requiredText,
              ),
              SizedBox(height: AppDs.space2.v),
              AppText(
                'lbl_print_service_areas'.tr,
                variant: AppTextVariant.caption,
              ),
              SizedBox(height: AppDs.space2.v),
              if (_areasLoading)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: AppDs.space3.v),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 18.adaptSize,
                        height: 18.adaptSize,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppDs.accentYellow,
                        ),
                      ),
                      SizedBox(width: AppDs.space2.h),
                      Expanded(
                        child: AppText(
                          'msg_print_areas_loading'.tr,
                          variant: AppTextVariant.secondary,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                AppText(
                  'msg_print_areas_global'.tr,
                  variant: AppTextVariant.secondary,
                ),
                SizedBox(height: AppDs.space2.v),
                Wrap(
                  spacing: AppDs.space2.h,
                  runSpacing: AppDs.space2.v,
                  children: _areaChoices
                      .map(
                        (area) => Chip(
                          label: Text(area.label),
                          backgroundColor: AppDs.accentYellow,
                          labelStyle: const TextStyle(
                            color: AppDs.onAccent,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide.none,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
            if (_step == 3) ...[
              PrintKycTextField(
                controller: _iban,
                label: 'lbl_print_iban'.tr,
                prefixIcon: Icons.account_balance_outlined,
                validator: saudiIbanText,
              ),
              PrintLocationPicker(
                latController: _lat,
                lngController: _lng,
                districtController: _district,
                onChanged: () => setState(() {}),
              ),
            ],
            if (_step == 4)
              PrintKycDocSection(
                requiredKinds: PrintKyc.riderRequiredKinds,
                optionalKinds: PrintKyc.riderOptionalKinds,
                docs: _docs,
                onPick: (kind) async {
                  final doc = await pickPrintKycFile(kind);
                  if (doc != null) setState(() => _docs[kind] = doc);
                },
                onClear: (kind) => setState(() => _docs[kind] = null),
              ),
            if (_step == 5) _buildReview(),
          ],
        ),
      ),
    );
  }

  Widget _buildReview() {
    final attachedDocs =
        _docs.values.whereType<PrintPickedDoc>().toList(growable: false);
    final missingRequired = PrintKyc.riderRequiredKinds
        .where((k) => _docs[k] == null)
        .map((k) => PrintKyc.labelKey(k).tr)
        .toList();
    final areaLabels = _areaChoices
        .where((a) => _areas.contains(a.code))
        .map((a) => a.label)
        .toList();
    final coords = [
      if (_lat.text.trim().isNotEmpty) _lat.text.trim(),
      if (_lng.text.trim().isNotEmpty) _lng.text.trim(),
    ].join(', ');

    return PrintKycReviewCard(
      children: [
        PrintKycReviewSection(
          title: 'lbl_print_step_identity'.tr,
          icon: Icons.person_outline_rounded,
          onEdit: () => setState(() => _step = 1),
          children: [
            PrintKycFactRow('lbl_print_owner_name'.tr, _name.text),
            PrintKycFactRow('lbl_print_phone'.tr, _phone.text),
            PrintKycFactRow('lbl_print_national_id'.tr, _nationalId.text),
          ],
        ),
        PrintKycReviewSection(
          title: 'lbl_print_step_vehicle'.tr,
          icon: Icons.two_wheeler_outlined,
          onEdit: () => setState(() => _step = 2),
          children: [
            PrintKycFactRow('lbl_print_vehicle'.tr, _vehicle.text),
            PrintKycFactRow('lbl_print_plate'.tr, _plate.text),
            PrintKycFactRow('lbl_print_district'.tr, _district.text),
            AppText(
              'lbl_print_service_areas'.tr,
              variant: AppTextVariant.caption,
            ),
            SizedBox(height: AppDs.space1.v),
            PrintKycReviewChips(
              items: areaLabels.isNotEmpty
                  ? areaLabels
                  : ['msg_print_areas_global'.tr],
              emptyLabel: 'msg_print_areas_global'.tr,
            ),
          ],
        ),
        PrintKycReviewSection(
          title: 'lbl_print_step_payout'.tr,
          icon: Icons.account_balance_outlined,
          onEdit: () => setState(() => _step = 3),
          children: [
            PrintKycFactRow('lbl_print_iban'.tr, _iban.text, stacked: true),
            PrintKycFactRow('lbl_print_map_pin'.tr, coords, stacked: true),
          ],
        ),
        PrintKycReviewSection(
          title: 'lbl_print_step_documents'.tr,
          icon: Icons.folder_outlined,
          onEdit: () => setState(() => _step = 4),
          children: [
            PrintKycFactRow('lbl_print_documents'.tr, '${attachedDocs.length}'),
            AppText(
              'lbl_print_docs_attached_list'.tr,
              variant: AppTextVariant.caption,
            ),
            SizedBox(height: AppDs.space2.v),
            PrintKycDocPreviewGrid(
              docs: attachedDocs,
              emptyLabel: 'msg_print_no_documents'.tr,
            ),
            if (missingRequired.isNotEmpty) ...[
              SizedBox(height: AppDs.space2.v),
              AppText(
                'msg_print_docs_missing_review'.tr,
                variant: AppTextVariant.caption,
                color: Theme.of(context).colorScheme.error,
              ),
              SizedBox(height: AppDs.space1.v),
              PrintKycReviewChips(items: missingRequired),
            ],
          ],
        ),
      ],
    );
  }
}

enum _RiderJobVariant { runBoard, slip }

class _RiderJobCard extends StatefulWidget {
  const _RiderJobCard({
    required this.job,
    required this.onChanged,
    this.variant = _RiderJobVariant.slip,
  });

  final PrintDeliveryInfo job;
  final VoidCallback onChanged;
  final _RiderJobVariant variant;

  @override
  State<_RiderJobCard> createState() => _RiderJobCardState();
}

class _RiderJobCardState extends State<_RiderJobCard> {
  final _repo = PrintRepository();
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final pickup = widget.job.pickupCode?.trim();
    if (pickup != null && pickup.isNotEmpty) {
      _code.text = pickup;
    }
  }

  @override
  void didUpdateWidget(covariant _RiderJobCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pickup = widget.job.pickupCode?.trim();
    if (pickup != null &&
        pickup.isNotEmpty &&
        _code.text.trim().isEmpty) {
      _code.text = pickup;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final action = riderNextAction(widget.job);
    if (action == null) return;
    setState(() => _busy = true);
    final PrintResult<PrintDeliveryInfo> result;
    if (action == 'accept') {
      result = await _repo.acceptDelivery(widget.job.id);
    } else {
      result = await _repo.advanceDelivery(
        deliveryId: widget.job.id,
        action: action,
        code: action == 'pickup' ? _code.text.trim() : null,
      );
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (result is PrintFailure<PrintDeliveryInfo>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    widget.onChanged();
  }

  VoidCallback? get _chat {
    final orderId = widget.job.orderId;
    if (orderId == null || widget.job.status == 'requested') return null;
    return () => NavigatorService.pushNamed(
          AppRoutes.printChatScreen,
          arguments: {
            'orderId': orderId,
            'thread': 'shop_rider',
            'viewer': 'rider',
          },
        );
  }

  VoidCallback? get _review {
    final orderId = widget.job.orderId;
    if (orderId == null || widget.job.status != 'delivered') return null;
    return () async {
      await showPrintReviewSheet(
        context: context,
        orderId: orderId,
        target: 'customer',
      );
      widget.onChanged();
    };
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final action = riderNextAction(job);
    final needsCode = action == 'pickup';

    if (widget.variant == _RiderJobVariant.runBoard) {
      return RiderRunBoard(
        job: job,
        busy: _busy,
        onAction: action == null ? null : _run,
        pickupController: needsCode ? _code : null,
        onChat: _chat,
        onReview: _review,
      );
    }

    return RiderDispatchSlip(
      job: job,
      busy: _busy,
      onAction: action == null ? null : _run,
      expanded: riderJobIsActive(job) || job.status == 'delivered',
      pickupController: needsCode ? _code : null,
      onChat: _chat,
      onReview: _review,
    );
  }
}
