import 'package:blaivo/features/home/sell_controller.dart';
import 'package:blaivo/features/home/sell_inputs.dart';
import 'package:blaivo/features/home/sell_models.dart';
import 'package:blaivo/features/home/sell_rules.dart';
import 'package:blaivo/features/home/sell_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:blaivo/features/home/rental_rules.dart';

// ---------- Étape 5 : prix ----------

class SellPriceStep extends StatelessWidget {
  const SellPriceStep({super.key, required this.controller});
  final SellController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final d = c.draft;
    final isRental = d.kind == ListingKind.location;
    final units = rentalUnitsFor(d.categoryId);
    final selected = d.rentalRates;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SellStepHeading(
          number: 5,
          title: isRental ? 'Formules et tarifs' : 'Prix',
          subtitle: isRental
              ? 'Choisissez les durées de location que vous proposez et fixez un prix pour chacune.'
              : 'Indiquez le prix de vente de votre véhicule.',
        ),
        const SizedBox(height: 14),
        _KindRecap(controller: c),
        const SizedBox(height: 18),
        if (isRental) ...[
          const SellFieldLabel('Formules proposées *'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final u in units)
                FilterChip(
                  label: Text(u.label),
                  selected: c.isRentalUnitSelected(u),
                  onSelected: (_) => c.toggleRentalUnit(u),
                  selectedColor: sellBlue,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: c.isRentalUnitSelected(u)
                        ? Colors.white
                        : sellTextBlue,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const SellBox(
            text:
                "Vous n'êtes pas obligé de proposer toutes les durées : activez seulement celles que vous souhaitez, puis indiquez un prix pour chacune.",
          ),
          for (final r in selected) ...[
            const SizedBox(height: 18),
            _MoneyField(
              key: ValueKey('rate-${r.unit.dbValue}'),
              label: '${r.unit.priceLabel} *',
              suffix: r.unit.priceSuffix,
              hint: r.unit.priceHint,
              cents: r.priceCents,
              onChanged: (v) => c.setRentalRatePrice(r.unit, v),
            ),
          ],
          if (selected.isNotEmpty) ...[
            const SizedBox(height: 14),
            SellBox(
              text: [for (final r in selected) r.unit.definition].join('\n'),
              icon: Icons.schedule,
            ),
          ],
                    const SizedBox(height: 24),
          _AvailabilitySection(controller: c),
        ] else ...[
          _MoneyField(
            key: const ValueKey('price-sale'),
            label: 'Prix de vente *',
            suffix: '€',
            hint: 'Ex : 12 990',
            cents: d.priceCents,
            onChanged: c.setPriceCents,
          ),
          const SizedBox(height: 14),
          const SellBox(text: 'Le prix est exprimé en euros.'),
        ],
      ],
    );
  }
}

/// Rappelle le choix Vente / Location fait à l'étape 1.
class _KindRecap extends StatelessWidget {
  const _KindRecap({required this.controller});
  final SellController controller;

  @override
  Widget build(BuildContext context) {
    final kind = controller.draft.kind;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sell_outlined, color: sellBlue, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Type d'annonce : ${kind?.label ?? 'non choisi'}",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: sellTextBlue,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => controller.jumpTo(SellStep.identification),
                child: const Text('Modifier'),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Text(
              "Changer le type d'annonce efface les prix saisis.",
              style: TextStyle(fontSize: 12, color: sellGrey),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyField extends StatefulWidget {
  const _MoneyField({
    super.key,
    required this.label,
    required this.suffix,
    required this.hint,
    required this.cents,
    required this.onChanged,
  });
  final String label;
  final String suffix;
  final String hint;
  final int? cents;
  final ValueChanged<int?> onChanged;

  @override
  State<_MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<_MoneyField> {
  late final TextEditingController _ctl;
  String? _error;

  @override
  void initState() {
    super.initState();
    final c = widget.cents;
    _ctl = TextEditingController(text: c == null ? '' : centsToInputText(c));
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    final error = validateEuroInput(v);
    setState(() => _error = error);
    final text = v.trim();
    widget.onChanged(
      error == null && text.isNotEmpty ? parseEuroToCents(text) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SellFieldLabel(widget.label),
        TextField(
          controller: _ctl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9 ,.]')),
          ],
          maxLength: 13,
          onChanged: _onChanged,
          decoration: sellInputDecoration(
            hint: widget.hint,
            suffix: widget.suffix,
            error: _error,
          ),
        ),
      ],
    );
  }
}

// ---------- Étape 6 : description ----------

class SellDescriptionStep extends StatefulWidget {
  const SellDescriptionStep({super.key, required this.controller});
  final SellController controller;

  @override
  State<SellDescriptionStep> createState() => _SellDescriptionStepState();
}

class _SellDescriptionStepState extends State<SellDescriptionStep> {
  late final TextEditingController _ctl;

  @override
  void initState() {
    super.initState();
    _ctl = TextEditingController(text: widget.controller.draft.description);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final d = c.draft;
    final len = d.description.trim().length;
    final hasPlate = textContainsPlate(d.description, d.privateData.plate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellStepHeading(
          number: 6,
          title: 'Description',
          subtitle: 'Décrivez votre véhicule pour renseigner les acheteurs.',
        ),
        const SizedBox(height: 18),
        const SellFieldLabel('Description *'),
        TextField(
          controller: _ctl,
          minLines: 7,
          maxLines: 12,
          maxLength: SellLimits.descriptionMax,
          textCapitalization: TextCapitalization.sentences,
          onChanged: c.setDescription,
          decoration: sellInputDecoration(
            hint: 'Décrivez votre véhicule en détail…',
            helper: len < SellLimits.descriptionMin
                ? 'Minimum ${SellLimits.descriptionMin} caractères'
                : null,
            error: hasPlate
                ? "La description ne doit pas contenir la plaque d'immatriculation."
                : null,
            showCounter: true,
          ),
        ),
        const SizedBox(height: 14),
        const SellBox(
          text:
              "Conseil : précisez l'état général, l'entretien, les options et les éventuels défauts.",
          icon: Icons.lightbulb_outline,
        ),
        const SizedBox(height: 10),
        const SellBox(
          text:
              "Pour votre sécurité, ne publiez ni numéro de téléphone, ni adresse e-mail, ni plaque d'immatriculation : les échanges passent par la messagerie Blaivo.",
          icon: Icons.lock_outline,
        ),
      ],
    );
  }
}

// ---------- Étape 7 : localisation ----------

class SellLocationStep extends StatefulWidget {
  const SellLocationStep({super.key, required this.controller});
  final SellController controller;

  @override
  State<SellLocationStep> createState() => _SellLocationStepState();
}

class _SellLocationStepState extends State<SellLocationStep> {
  late final TextEditingController _city;
  late final TextEditingController _postal;

  @override
  void initState() {
    super.initState();
    final d = widget.controller.draft;
    _city = TextEditingController(text: d.city);
    _postal = TextEditingController(text: d.postalCode);
  }

  @override
  void dispose() {
    _city.dispose();
    _postal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final d = c.draft;
    final country = d.locationCountry ?? d.registrationCountry;
    final postalDigits = postalCodeDigits(country);
    final numericPostal = postalDigits != null;
    final detected = [d.region, d.department, d.province, d.canton]
        .whereType<String>()
        .join(' · ');
    final postalError = d.postalCode.trim().isEmpty
        ? null
        : validatePostalCode(countryCode: country, input: d.postalCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellStepHeading(
          number: 7,
          title: 'Coordonnées et localisation',
          subtitle: 'Indiquez où se trouve le véhicule.',
        ),
        const SizedBox(height: 18),
        const SellFieldLabel('Pays'),
        DropdownButtonFormField<String>(
          value: country,
          isExpanded: true,
          decoration: sellInputDecoration(),
          items: [
            for (final co in sellCountries)
              DropdownMenuItem(value: co.code, child: Text(co.name)),
          ],
          onChanged: (v) {
            if (v != null) c.setLocationCountry(v);
          },
        ),
        const SizedBox(height: 18),
        const SellFieldLabel('Ville *'),
        TextField(
          controller: _city,
          maxLength: SellLimits.cityMax,
          textCapitalization: TextCapitalization.words,
          onChanged: c.setCity,
          decoration: sellInputDecoration(hint: cityExample(country) ?? 'Ville'),
        ),
        const SizedBox(height: 18),
        const SellFieldLabel('Code postal *'),
        TextField(
          controller: _postal,
          maxLength: postalDigits ?? 10,
          keyboardType:
              numericPostal ? TextInputType.number : TextInputType.text,
          inputFormatters: numericPostal
              ? [FilteringTextInputFormatter.digitsOnly]
              : const <TextInputFormatter>[],
          onChanged: c.setPostalCode,
          decoration: sellInputDecoration(
                       hint: postalCodeExample(country) ?? 'Code postal',
            helper: detected.isEmpty ? null : 'Zone détectée : $detected',
            error: postalError,
          ),
        ),
        const SizedBox(height: 16),
        const SellBox(
          text:
              "Votre adresse exacte ne sera pas publiée. Seules la ville et le code postal seront visibles.",
          icon: Icons.lock_outline,
        ),
        const SizedBox(height: 10),
        const SellBox(
          text:
              "Les acheteurs vous contacteront par la messagerie Blaivo. Aucun numéro de téléphone n'est publié.",
          icon: Icons.chat_bubble_outline,
        ),
      ],
    );
  }
}

// ---------- Disponibilités (location) ----------

class _AvailabilitySection extends StatelessWidget {
  const _AvailabilitySection({required this.controller});
  final SellController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final selectedCount = c.draft.availability.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1, color: sellLine),
        const SizedBox(height: 20),
        const SellFieldLabel('Jours et horaires de disponibilité *'),
        const SellBox(
          text:
              "Aucun jour n'est sélectionné à votre place. Activez les jours où vous acceptez les locations, puis choisissez l'heure de début et l'heure de fin.",
        ),
        const SizedBox(height: 12),
        for (final day in RentalDay.values)
          _DayTile(controller: c, day: day, canCopy: selectedCount > 1),
        const SizedBox(height: 22),
        _BlockedPeriodsSection(controller: c),
      ],
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.controller,
    required this.day,
    required this.canCopy,
  });
  final SellController controller;
  final RentalDay day;
  final bool canCopy;

  Future<void> _pick(BuildContext context, {required bool isStart}) async {
    final a = controller.availabilityFor(day);
    if (a == null) return;
    final current = isStart ? a.startMinutes : a.endMinutes;
    final initial = current ?? (isStart ? 9 * 60 : 18 * 60);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
      helpText: isStart ? 'Heure de début' : 'Heure de fin',
      cancelText: 'Annuler',
      confirmText: 'Valider',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null) return;
    final minutes = picked.hour * 60 + picked.minute;
    if (isStart) {
      controller.setDayStart(day, minutes);
    } else {
      controller.setDayEnd(day, minutes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = controller.availabilityFor(day);
    final selected = a != null;
    final start = a?.startMinutes;
    final end = a?.endMinutes;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 4, 10, 4),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFF1F4F9) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected ? sellBlue : sellLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  day.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: selected ? sellBlue : sellTextBlue,
                  ),
                ),
              ),
              if (!selected)
                const Text(
                  'Indisponible',
                  style: TextStyle(fontSize: 13, color: sellGrey),
                ),
              Switch(
                value: selected,
                activeTrackColor: sellBlue,
                onChanged: (_) => controller.toggleDay(day),
              ),
            ],
          ),
          if (selected) ...[
            Row(
              children: [
                Expanded(
                  child: _PickButton(
                    label: 'Début',
                    value: minutesToHHMM(start),
                    onTap: () => _pick(context, isStart: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PickButton(
                    label: 'Fin',
                    value: minutesToHHMM(end),
                    onTap: () => _pick(context, isStart: false),
                  ),
                ),
              ],
            ),
            if (start != null && end != null && canCopy)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => controller.copyHoursToSelectedDays(day),
                  child: const Text(
                    'Appliquer ces horaires à tous les jours sélectionnés',
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _PickButton extends StatelessWidget {
  const _PickButton({
    required this.label,
    required this.value,
    required this.onTap,
  });
  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: sellBlue,
        minimumSize: const Size.fromHeight(46),
        side: const BorderSide(color: sellLine),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        '$label : ${value ?? 'choisir'}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _BlockedPeriodsSection extends StatefulWidget {
  const _BlockedPeriodsSection({required this.controller});
  final SellController controller;

  @override
  State<_BlockedPeriodsSection> createState() => _BlockedPeriodsSectionState();
}

class _BlockedPeriodsSectionState extends State<_BlockedPeriodsSection> {
  DateTime? _start;
  DateTime? _end;
  String? _error;

  Future<void> _pickDate({required bool isStart}) async {
    final now = dateOnly(DateTime.now());
    final base = isStart ? _start : (_end ?? _start);
    final initial = base ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: DateTime(now.year + 3, now.month, now.day),
      helpText: isStart ? 'Date de début' : 'Date de fin',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
      _error = null;
    });
  }

  void _add() {
    final error = widget.controller.addBlockedPeriod(_start, _end);
    setState(() {
      _error = error;
      if (error == null) {
        _start = null;
        _end = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final periods = widget.controller.draft.blockedPeriods;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellFieldLabel("Périodes d'indisponibilité (facultatif)"),
        const SellBox(
          text:
              "Ajoutez les dates où votre véhicule n'est pas disponible, par exemple pendant vos vacances. Aucune période n'est ajoutée à votre place.",
        ),
        const SizedBox(height: 12),
        for (final p in periods)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 2, 4, 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F4F9),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.event_busy, color: sellBlue, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Du ${formatDateFr(p.start)} au ${formatDateFr(p.end)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: sellTextBlue,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Supprimer cette période',
                  onPressed: () => widget.controller.removeBlockedPeriod(p.id),
                  icon: const Icon(Icons.delete_outline, color: sellBlue),
                ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: _PickButton(
                label: 'Début',
                value: _start == null ? null : formatDateFr(_start!),
                onTap: () => _pickDate(isStart: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PickButton(
                label: 'Fin',
                value: _end == null ? null : formatDateFr(_end!),
                onTap: () => _pickDate(isStart: false),
              ),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          SellBox(text: _error!, tone: SellTone.error),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: const Text('Ajouter cette période'),
            style: OutlinedButton.styleFrom(
              foregroundColor: sellBlue,
              minimumSize: const Size.fromHeight(46),
              side: const BorderSide(color: sellBlue),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
