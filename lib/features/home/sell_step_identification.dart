import 'package:blaivo/features/home/blaivo_browse_page.dart'
    show blaivoCategories;
import 'package:blaivo/features/home/sell_controller.dart';
import 'package:blaivo/features/home/sell_models.dart';
import 'package:blaivo/features/home/sell_rules.dart';
import 'package:blaivo/features/home/sell_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ---------- Écran 1 : choix de la catégorie ----------

class SellCategoryGrid extends StatelessWidget {
  const SellCategoryGrid({super.key, required this.controller});
  final SellController controller;

  static const _notes = {'scooters': 'Immatriculés uniquement'};

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellStepHeading(
          number: 1,
          title: 'Identification',
          subtitle: 'Choisissez le type de véhicule ou de machine.',
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.3,
          children: [
            for (final c in blaivoCategories)
              _CategoryCard(
                label: c.label,
                icon: c.icon,
                enabled: sellRuleFor(c.id)?.enabled ?? false,
                selected: controller.draft.categoryId == c.id,
                note: _notes[c.id],
                onTap: () => controller.selectCategory(c.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const SellBox(
          text: 'Vous pourrez ensuite préciser les détails de votre annonce.',
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.selected,
    required this.onTap,
    this.note,
  });
  final String label;
  final IconData icon;
  final bool enabled;
  final bool selected;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: selected ? const Color(0xFFE6F6F8) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? sellTurquoise : sellLine,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 34, color: sellBlue),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: sellBlue,
                  ),
                ),
                if (!enabled)
                  const Text(
                    'Bientôt disponible',
                    style: TextStyle(fontSize: 11, color: sellGrey),
                  )
                else if (note != null)
                  Text(
                    note!,
                    style: const TextStyle(fontSize: 11, color: sellGrey),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- Écran 2 : vente ou location, pays, plaque ----------

class SellIdentificationDetails extends StatefulWidget {
  const SellIdentificationDetails({super.key, required this.controller});
  final SellController controller;

  @override
  State<SellIdentificationDetails> createState() =>
      _SellIdentificationDetailsState();
}

class _SellIdentificationDetailsState extends State<SellIdentificationDetails> {
  late final TextEditingController _plate;

  @override
  void initState() {
    super.initState();
    _plate = TextEditingController(
      text: widget.controller.draft.privateData.plate ?? '',
    );
  }

  @override
  void dispose() {
    _plate.dispose();
    super.dispose();
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: sellTextBlue,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final d = c.draft;
    final r = c.rule;
    // Plaque et pays : seulement pour les catégories immatriculées.
    final needsPlate = r?.requiresPlate ?? true;
    final showCountry = r?.showsRegistrationCountry ?? true;
    final identifiers = c.visibleIdentifierFields;
    final lookupAvailable = c.services.plateLookup.isAvailable;
    final isFrance = d.registrationCountry == 'FR';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellStepHeading(number: 1, title: 'Identification'),
        const SizedBox(height: 18),
        _label("Type d'annonce"),
        Row(
          children: [
            Expanded(
              child: _KindButton(
                label: ListingKind.vente.label,
                selected: d.kind == ListingKind.vente,
                onTap: () => c.setKind(ListingKind.vente),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KindButton(
                label: ListingKind.location.label,
                selected: d.kind == ListingKind.location,
                onTap: () => c.setKind(ListingKind.location),
              ),
            ),
          ],
        ),
        if (showCountry) ...[
          const SizedBox(height: 20),
          _label("Pays d'immatriculation"),
          DropdownButtonFormField<String>(
            value: d.registrationCountry,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            items: [
              for (final country in sellCountries)
                DropdownMenuItem(
                  value: country.code,
                  child: Text(country.name),
                ),
            ],
            onChanged: (v) {
              if (v != null) c.setCountry(v);
            },
          ),
        ],
        if (needsPlate) ...[
          const SizedBox(height: 20),
          _label("Plaque d'immatriculation *"),
          Row(
            children: [
              Container(
                width: 48,
                height: 56,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFF1B4DB3),
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(14),
                  ),
                ),
                child: Text(
                  d.registrationCountry,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _plate,
                  onChanged: c.setPlate,
                  maxLength: 16,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [_UpperCaseFormatter()],
                  decoration: InputDecoration(
                    counterText: '',
                    hintText:
                        isFrance ? 'AA-123-AA' : "Plaque d'immatriculation",
                    filled: true,
                    fillColor: Colors.white,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.horizontal(
                        right: Radius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const SellBox(text: plateCheckDisclaimer, icon: Icons.lock_outline),
          const SizedBox(height: 12),
          if (!lookupAvailable)
            const SellBox(
              text:
                  "Identification automatique : bientôt disponible. Vous renseignerez les caractéristiques de votre véhicule à l'étape suivante.",
              icon: Icons.search_off,
            )
          else ...[
            OutlinedButton(
              onPressed: c.lookupState == PlateLookupState.loading
                  ? null
                  : c.lookupPlate,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: sellBlue,
              ),
              child: Text(
                c.lookupState == PlateLookupState.loading
                    ? 'Recherche…'
                    : 'Identifier mon véhicule',
              ),
            ),
            if (c.lookupMessage != null) ...[
              const SizedBox(height: 10),
              SellBox(
                text: c.lookupMessage!,
                tone: c.lookupState == PlateLookupState.failed
                    ? SellTone.error
                    : SellTone.info,
              ),
            ],
          ],
        ],
        // Champs d'identification propres à la catégorie (numéro de cadre…).
        if (identifiers.isNotEmpty) ...[
          const SizedBox(height: 20),
          for (final f in identifiers)
            _IdentifierInput(
              controller: c,
              rule: f,
              showOptionalHint: r?.showsOptionalHint ?? false,
            ),
        ],
      ],
    );
  }
}

class _KindButton extends StatelessWidget {
  const _KindButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? sellBlue : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sellBlue, width: 1.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : sellBlue,
          ),
        ),
      ),
    );
  }
}
/// Met la saisie en majuscules pendant qu'on tape ou qu'on colle.
class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase();
    if (upper.length != newValue.text.length) {
      return TextEditingValue(
        text: upper,
        selection: TextSelection.collapsed(offset: upper.length),
      );
    }
    return newValue.copyWith(text: upper);
  }
}


/// Un champ d'identification propre à la catégorie (texte ou liste).
/// Le oui/non sera ajouté à la partie 4.
class _IdentifierInput extends StatelessWidget {
  const _IdentifierInput({
    required this.controller,
    required this.rule,
    required this.showOptionalHint,
  });
  final SellController controller;
  final SellFieldRule rule;
  final bool showOptionalHint;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final f = rule;
    final value = c.identifierValue(f);
    final text = '${f.label}${f.isRequired ? ' *' : ''}';
    final label = (showOptionalHint && !f.isRequired)
        ? SellOptionalLabel(text)
        : SellFieldLabel(text);
    final helper =
        f.isPrivate ? "Privé : jamais affiché dans l'annonce." : f.hint;

    Widget input = const SizedBox.shrink();
    if (f.type == SellFieldType.text) {
      input = TextFormField(
        key: ValueKey('identifier-${f.key}'),
        initialValue: value is String ? value : '',
        maxLength: 40,
        onChanged: (v) => c.setIdentifier(f, v),
        decoration: sellInputDecoration(helper: helper),
      );
    } else if (f.type == SellFieldType.choice) {
      final current =
          value is String && f.choices.any((x) => x.value == value)
              ? value
              : null;
      final detail = c.draft.specs['${f.key}_other'];
      input = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            key: ValueKey('identifier-${f.key}'),
            value: current,
            isExpanded: true,
            hint: const Text('Choisir'),
            decoration: sellInputDecoration(helper: helper),
            items: [
              if (!f.isRequired)
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text('Non précisé'),
                ),
              for (final ch in f.choices)
                DropdownMenuItem<String>(
                  value: ch.value,
                  child: Text(ch.label),
                ),
            ],
            onChanged: (v) =>
                c.setIdentifier(f, (v == null || v.isEmpty) ? null : v),
          ),
          if (f.otherDetail && !f.isPrivate && value == 'other')
            SellOtherDetailField(
              key: ValueKey('identifier-${f.key}-other'),
              initialValue: detail is String ? detail : '',
              onChanged: (v) => c.setSpec('${f.key}_other', v),
            ),
        ],
      );
        } else if (f.type == SellFieldType.yesNo) {
      input = SellYesNoField(
        key: ValueKey('identifier-${f.key}'),
        value: value is bool ? value : null,
        onChanged: (v) => c.setIdentifier(f, v),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [label, input],
      ),
    );
  }
}
