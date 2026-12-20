import 'package:blaivo/features/home/home_widgets.dart';
import 'package:blaivo/features/home/sell_controller.dart';
import 'package:blaivo/features/home/sell_services.dart';
import 'package:blaivo/features/home/sell_step_identification.dart';
import 'package:blaivo/features/home/sell_step_offer.dart';
import 'package:blaivo/features/home/sell_step_vehicle.dart';
import 'package:blaivo/features/home/sell_widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:blaivo/features/home/sell_step_photos.dart';
import 'package:blaivo/features/home/sell_step_review.dart';

/// Le parcours « Déposer une annonce » : cadre commun aux 8 étapes.
class BlaivoSellPage extends StatefulWidget {
  const BlaivoSellPage({
    super.key,
    this.services = const SellServices.notConnected(),
  });
  final SellServices services;

  @override
  State<BlaivoSellPage> createState() => _BlaivoSellPageState();
}

class _BlaivoSellPageState extends State<BlaivoSellPage> {
  late final SellController _c;

  @override
  void initState() {
    super.initState();
    _c = SellController(services: widget.services);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _leave() {
    if (mounted) context.go('/');
  }

  Future<void> _confirmQuit() async {
    // Rien de saisi : on quitte sans poser de question.
    if (_c.draft.categoryId == null) {
      _leave();
      return;
    }
    final quit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Quitter la création de l'annonce ?"),
        content: Text(
          _c.draftIsPersisted
              ? 'Enregistrez votre brouillon avant de quitter si vous voulez le retrouver.'
              : kDraftNotSavedNotice,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text("Continuer l'annonce"),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
    if (quit == true) _leave();
  }

  void _onBack() {
    if (!_c.back()) _confirmQuit();
  }

  Widget _stepBody() {
    switch (_c.step) {
      case SellStep.identification:
        return _c.identificationScreen == 0
            ? SellCategoryGrid(controller: _c)
            : SellIdentificationDetails(controller: _c);
      case SellStep.characteristics:
        return SellCharacteristicsStep(controller: _c);
      case SellStep.equipment:
        return SellEquipmentStep(controller: _c);
      case SellStep.photos:
        return SellPhotosStep(controller: _c);
      case SellStep.price:
        return SellPriceStep(controller: _c);
      case SellStep.description:
        return SellDescriptionStep(controller: _c);
      case SellStep.location:
        return SellLocationStep(controller: _c);
      case SellStep.review:
        return SellReviewStep(controller: _c);
      default:
        // Étapes 4 (Photos) et 8 (Vérification) : pas encore construites.
        return _PendingStep(step: _c.step);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBack();
      },
      child: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          final issues = _c.currentIssues;
          return Scaffold(
            backgroundColor: sellBlue,
            body: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.of(context).padding.top + 12,
                    8,
                    18,
                  ),
                  child: Row(
                    children: [
                      const BlaivoLogoLockup(),
                      const Spacer(),
                      IconButton(
                        onPressed: _confirmQuit,
                        tooltip: 'Fermer',
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            key: ValueKey(
                              '${_c.step.index}-${_c.identificationScreen}',
                            ),
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Déposer une annonce',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: sellBlue,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Étape ${_c.step.number} sur ${_c.stepCount}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: sellGrey,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _Progress(
                                  current: _c.step.index,
                                  total: _c.stepCount,
                                ),
                                const SizedBox(height: 20),
                                if (!_c.draftIsPersisted) ...[
                                  const SellBox(
                                    text: kDraftNotSavedNotice,
                                    tone: SellTone.warning,
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                _stepBody(),
                                if (_c.showIssues && issues.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  SellIssuesBox(issues: issues),
                                ],
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.fromLTRB(
                            12,
                            10,
                            20,
                            10 + MediaQuery.of(context).padding.bottom,
                          ),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(top: BorderSide(color: sellLine)),
                          ),
                          child: Row(
                            children: [
                              TextButton.icon(
                                onPressed: _onBack,
                                icon: const Icon(Icons.arrow_back, size: 20),
                                label: const Text(
                                  'Retour',
                                  style: TextStyle(
                                    decoration: TextDecoration.underline,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: sellBlue,
                                ),
                              ),
                              const Spacer(),
                              if (_c.step != SellStep.review)
                                FilledButton(
                                  onPressed: _c.tryContinue,
                                  style: FilledButton.styleFrom(
                                   backgroundColor: sellBlue,
                                    minimumSize: const Size(150, 52),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  child: const Text(
                                    'Continuer',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.current, required this.total});
  final int current; // numéro de l'étape en cours, à partir de 0
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 3,
                color: i <= current ? sellTurquoise : sellLine,
              ),
            ),
          Container(
            width: i == current ? 18 : 12,
            height: i == current ? 18 : 12,
            decoration: BoxDecoration(
              color: i <= current ? sellTurquoise : sellLine,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ],
    );
  }
}

/// Étapes pas encore construites : indiquées comme telles, sans rien simuler.
class _PendingStep extends StatelessWidget {
  const _PendingStep({required this.step});
  final SellStep step;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SellStepHeading(number: step.number, title: step.title),
        const SizedBox(height: 16),
        const SellBox(
          text:
              "Cette étape n'est pas encore construite. Elle arrive dans un prochain lot.",
          tone: SellTone.warning,
        ),
      ],
    );
  }
}
