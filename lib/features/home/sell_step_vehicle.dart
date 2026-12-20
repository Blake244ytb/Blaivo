import 'package:blaivo/features/home/sell_controller.dart';
import 'package:blaivo/features/home/sell_models.dart';
import 'package:blaivo/features/home/sell_rules.dart';
import 'package:blaivo/features/home/sell_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

InputDecoration _deco({String? hint, String? suffix, String? helper}) =>
    InputDecoration(
      hintText: hint,
      suffixText: suffix,
      helperText: helper,
      counterText: '',
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );

/// 4.0 -> "4", 4.5 -> "4,5"
String _numText(num v) {
  if (v is int || v == v.roundToDouble()) return v.toInt().toString();
  return v.toString().replaceAll('.', ',');
}

// ---------- Étape 2 : caractéristiques ----------

class SellCharacteristicsStep extends StatelessWidget {
  const SellCharacteristicsStep({super.key, required this.controller});
  final SellController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final d = c.draft;
    final r = c.rule;
    // Année, kilométrage, carburant : obligatoires par défaut.
    final yearMode = r?.yearMode ?? SellFieldMode.mandatory;
    final mileageMode = r?.mileageMode ?? SellFieldMode.mandatory;
    final fuelMode = r?.fuelMode ?? SellFieldMode.mandatory;
    final hintOn = r?.showsOptionalHint ?? false;
    final yearBase = r?.yearLabel ?? 'Année de mise en circulation';
    final maxYear = DateTime.now().year + 1;
    final years = <int>[for (var y = maxYear; y >= SellLimits.minYear; y--) y];
    // Quand le carburant change, les champs liés au carburant sont recréés.
    final fuelKey = d.fuel?.name ?? 'none';
    // Kilométrage : limite propre à la catégorie, sinon 7 chiffres comme avant.
    final mileageMaxKm = r?.mileageMaxKm;
    final mileageDigits =
        mileageMaxKm == null ? 7 : mileageMaxKm.toString().length;

    // Nom d'un champ : la mention « Facultatif » n'apparaît que si la
    // catégorie le demande (jamais pour les catégories existantes).
    Widget lab(String text, {required bool optional}) =>
        (hintOn && optional) ? SellOptionalLabel(text) : _label(text);

    // Un champ propre à la catégorie, avec son titre de section si besoin.
    // Sans section, le résultat est exactement celui d'avant.
    String? lastSection;
    List<Widget> specField(SellFieldRule f) {
      final s = f.section;
      final showTitle = s != null && s != lastSection;
      if (s != null) lastSection = s;
      return [
        if (showTitle) ...[
          const SizedBox(height: 24),
          _SectionTitle(s!),
          const SizedBox(height: 12),
        ] else
          const SizedBox(height: 18),
        lab(
          '${f.label}${f.isRequired ? ' *' : ''}',
          optional: !f.isRequired,
        ),
        _SpecInput(rule: f, sell: c, fuelKey: fuelKey),
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellStepHeading(
          number: 2,
          title: 'Caractéristiques',
          subtitle: 'Renseignez les informations principales de votre véhicule.',
        ),
        const SizedBox(height: 14),
        const SellBox(
          text:
              'Ces informations sont déclarées par vous. Blaivo ne les vérifie pas.',
          icon: Icons.fact_check_outlined,
        ),
        for (final f in c.visibleFields)
          if (f.placement == SellFieldPlacement.beforeBrand) ...specField(f),
        const SizedBox(height: 18),
        _label('Marque *'),
        TextFormField(
          key: const ValueKey('brand'),
          initialValue: d.brand ?? '',
          maxLength: SellLimits.brandMax,
          textCapitalization: TextCapitalization.words,
          onChanged: c.setBrand,
          decoration: _deco(hint: r?.brandHint ?? 'Ex : Renault'),
        ),
                for (final f in c.visibleFields)
          if (f.placement == SellFieldPlacement.afterBrand) ...specField(f),
        const SizedBox(height: 18),
        _label('Modèle *'),
        TextFormField(
          key: const ValueKey('model'),
          initialValue: d.model ?? '',
          maxLength: SellLimits.modelMax,
          textCapitalization: TextCapitalization.words,
          onChanged: c.setModel,
          decoration: _deco(hint: r?.modelHint ?? 'Ex : Clio'),
        ),
        for (final f in c.visibleFields)
          if (f.placement == SellFieldPlacement.afterModel) ...specField(f),
        if (yearMode != SellFieldMode.hidden) ...[
          const SizedBox(height: 18),
          lab(
            yearMode == SellFieldMode.mandatory ? '$yearBase *' : yearBase,
            optional: yearMode == SellFieldMode.optional,
          ),
          DropdownButtonFormField<int>(
            key: const ValueKey('year'),
            value: years.contains(d.year) ? d.year : null,
            isExpanded: true,
            hint: const Text('Sélectionner une année'),
            decoration: _deco(),
            items: [
              if (yearMode == SellFieldMode.optional)
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('Non précisé'),
                ),
              for (final y in years)
                DropdownMenuItem<int>(value: y, child: Text('$y')),
            ],
            onChanged: c.setYear,
          ),
        ],
        if (mileageMode != SellFieldMode.hidden) ...[
          const SizedBox(height: 18),
          lab(
            mileageMode == SellFieldMode.mandatory
                ? 'Kilométrage *'
                : 'Kilométrage',
            optional: mileageMode == SellFieldMode.optional,
          ),
          TextFormField(
            key: const ValueKey('mileage'),
            initialValue: d.mileageKm?.toString() ?? '',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: mileageDigits,
            onChanged: (v) => c.setMileage(v.isEmpty ? null : int.tryParse(v)),
            decoration:
                _deco(hint: r?.mileageHint ?? 'Ex : 125000', suffix: 'km'),
          ),
        ],
        if (fuelMode != SellFieldMode.hidden) ...[
          const SizedBox(height: 18),
          lab(
            fuelMode == SellFieldMode.mandatory ? 'Carburant *' : 'Carburant',
            optional: fuelMode == SellFieldMode.optional,
          ),
          DropdownButtonFormField<FuelType>(
            key: const ValueKey('fuel'),
            value: d.fuel,
            isExpanded: true,
            hint: const Text('Choisir un carburant'),
            decoration: _deco(),
            items: [
              if (fuelMode == SellFieldMode.optional)
                const DropdownMenuItem<FuelType>(
                  value: null,
                  child: Text('Non précisé'),
                ),
              for (final f in FuelType.values)
                DropdownMenuItem<FuelType>(value: f, child: Text(f.label)),
            ],
            onChanged: c.setFuel,
          ),
        ],
        for (final f in c.visibleFields)
          if (f.placement == SellFieldPlacement.normal) ...specField(f),
      ],
    );
  }
}

/// Titre de section de l'étape 2 (seulement pour les catégories qui en ont).
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: sellTextBlue,
      ),
    );
  }
}

/// Un champ propre à la catégorie, construit d'après sa règle.
class _SpecInput extends StatelessWidget {
  const _SpecInput({
    required this.rule,
    required this.sell,
    required this.fuelKey,
  });
  final SellFieldRule rule;
  final SellController sell;
  final String fuelKey;

  @override
  Widget build(BuildContext context) {
    final f = rule;
    final spec = sell.draft.specs[f.key];
    final key = ValueKey('spec-${f.key}-$fuelKey');

    switch (f.type) {
      case SellFieldType.text:
        return TextFormField(
          key: key,
          initialValue: spec is String ? spec : '',
          maxLength: 100,
          onChanged: (v) => sell.setSpec(f.key, v),
          decoration: _deco(helper: f.hint, suffix: f.unit),
        );
      case SellFieldType.integer:
        return TextFormField(
          key: key,
          initialValue: spec is int ? '$spec' : '',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 8,
          onChanged: (v) =>
              sell.setSpec(f.key, v.isEmpty ? null : int.tryParse(v)),
          decoration: _deco(helper: f.hint, suffix: f.unit),
        );
      case SellFieldType.decimal:
        return TextFormField(
          key: key,
          initialValue: spec is num ? _numText(spec) : '',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          maxLength: 8,
          onChanged: (v) => sell.setSpec(
            f.key,
            v.isEmpty ? null : double.tryParse(v.replaceAll(',', '.')),
          ),
          decoration: _deco(helper: f.hint, suffix: f.unit),
        );
      case SellFieldType.choice:
        final current =
            spec is String && f.choices.any((x) => x.value == spec) ? spec : null;
        final dropdown = DropdownButtonFormField<String>(
          key: key,
          value: current,
          isExpanded: true,
          hint: const Text('Choisir'),
          decoration: _deco(helper: f.hint),
          items: [
            if (!f.isRequired)
              const DropdownMenuItem<String>(
                value: '',
                child: Text('Non précisé'),
              ),
            for (final ch in f.choices)
              DropdownMenuItem<String>(value: ch.value, child: Text(ch.label)),
          ],
          onChanged: (v) =>
              sell.setSpec(f.key, (v == null || v.isEmpty) ? null : v),
        );
        // Sans « Autre + précision », l'écran reste exactement le même.
        if (!f.otherDetail || spec != 'other') return dropdown;
        final detail = sell.draft.specs['${f.key}_other'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            dropdown,
            SellOtherDetailField(
              key: ValueKey('spec-${f.key}-other'),
              initialValue: detail is String ? detail : '',
              onChanged: (v) => sell.setSpec('${f.key}_other', v),
            ),
          ],
        );
              case SellFieldType.yesNo:
        return SellYesNoField(
          key: key,
          value: spec is bool ? spec : null,
          onChanged: (v) => sell.setSpec(f.key, v),
        );
              case SellFieldType.yesNo:
        return SellYesNoField(
          key: key,
          value: spec is bool ? spec : null,
          onChanged: (v) => sell.setSpec(f.key, v),
        );
        
      case SellFieldType.intChoice:
        return Wrap(
          key: key,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final ch in f.choices)
              ChoiceChip(
                label: Text(ch.label),
                selected: spec == int.parse(ch.value),
                selectedColor: const Color(0xFFD6F0F3),
                onSelected: (on) =>
                    sell.setSpec(f.key, on ? int.parse(ch.value) : null),
              ),
          ],
        );
    }
  }
}

// ---------- Étape 3 : équipements ----------

class SellEquipmentStep extends StatelessWidget {
  const SellEquipmentStep({super.key, required this.controller});
  final SellController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final groups = c.visibleEquipmentGroups;
    final allowsOther = c.rule?.allowsOtherEquipment ?? false;
    final hintOn = c.rule?.showsOptionalHint ?? false;
    // Message propre à la catégorie, seulement si des groupes sont masqués
    // (ex. cadre seul). Sans réglage, rien ne change.
    final hiddenMessage =
        c.hasHiddenEquipment ? c.rule?.equipmentHiddenMessage : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellStepHeading(
          number: 3,
          title: 'Équipements et options',
          subtitle: 'Sélectionnez les équipements de votre véhicule.',
        ),
        const SizedBox(height: 14),
        if (groups.isEmpty)
          SellBox(
            text: hiddenMessage ??
                (allowsOther
                    ? 'Aucun équipement prédéfini pour cette catégorie : vous pouvez en ajouter un ci-dessous.'
                    : 'Aucun équipement à renseigner pour cette catégorie.'),
          )
        else
          for (final g in groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: Text(
                g.label,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: sellTextBlue,
                ),
              ),
            ),
            for (final item in g.items)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: sellTurquoise,
                title: Text(item.label),
                value: c.draft.equipment.contains(item.key),
                onChanged: (_) => c.toggleEquipment(item.key),
              ),
          ],
        // « Autre équipement » : à la fin de la liste, pour toute catégorie.
        if (allowsOther) ...[
          const SizedBox(height: 6),
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: sellTurquoise,
            title: const Text('Autre équipement'),
            value: c.hasOtherEquipment,
            onChanged: (v) => c.setOtherEquipmentChecked(v ?? false),
          ),
          if (c.hasOtherEquipment) ...[
            const SizedBox(height: 8),
            hintOn
                ? const SellOptionalLabel('Précisez votre équipement')
                : _label('Précisez votre équipement'),
            TextFormField(
              key: const ValueKey('other-equipment'),
              initialValue: c.draft.otherEquipment,
              minLines: 2,
              maxLines: 4,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              onChanged: c.setOtherEquipment,
              decoration: _deco(
                hint: 'Un ou plusieurs équipements, séparés par des virgules',
              ),
            ),
          ],
        ],
        const SizedBox(height: 12),
        const SellBox(
          text:
              "Cette étape est facultative : vous pouvez continuer sans rien cocher.",
        ),
      ],
    );
  }
}
