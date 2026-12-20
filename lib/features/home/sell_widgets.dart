import 'package:flutter/material.dart';

const Color sellBlue = Color(0xFF072A5C);
const Color sellTurquoise = Color(0xFF0898A8);
const Color sellTextBlue = Color(0xFF0B3A75);
const Color sellGrey = Color(0xFF7C93B5);
const Color sellLine = Color(0xFFD5DCE8);

enum SellTone { info, warning, error }

/// Encadré d'information, d'avertissement ou d'erreur.
class SellBox extends StatelessWidget {
  const SellBox({
    super.key,
    required this.text,
    this.icon,
    this.tone = SellTone.info,
  });
  final String text;
  final IconData? icon;
  final SellTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, defaultIcon) = switch (tone) {
      SellTone.info => (
          const Color(0xFFE8F2FB),
          const Color(0xFF1F5FA8),
          Icons.info_outline,
        ),
      SellTone.warning => (
          const Color(0xFFFFF4D6),
          const Color(0xFF6B4E00),
          Icons.warning_amber_rounded,
        ),
      SellTone.error => (
          const Color(0xFFFDECEA),
          const Color(0xFFB3261E),
          Icons.error_outline,
        ),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? defaultIcon, color: fg, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: fg, fontSize: 14, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Liste des champs à corriger.
class SellIssuesBox extends StatelessWidget {
  const SellIssuesBox({super.key, required this.issues});
  final List<String> issues;

  @override
  Widget build(BuildContext context) {
    const fg = Color(0xFFB3261E);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'À corriger pour continuer :',
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          for (final i in issues)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '• $i',
                style: const TextStyle(color: fg, fontSize: 14, height: 1.3),
              ),
            ),
        ],
      ),
    );
  }
}

/// Numéro dans un rond + titre de l'étape.
class SellStepHeading extends StatelessWidget {
  const SellStepHeading({
    super.key,
    required this.number,
    required this.title,
    this.subtitle,
  });
  final int number;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: sellBlue,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: sellTextBlue,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: const TextStyle(fontSize: 14, color: sellGrey),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
/// Étiquette au-dessus d'un champ.
class SellFieldLabel extends StatelessWidget {
  const SellFieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
  }
}

/// Style commun des champs du parcours Vendre.
InputDecoration sellInputDecoration({
  String? hint,
  String? suffix,
  String? helper,
  String? error,
  bool showCounter = false,
}) {
  return InputDecoration(
    hintText: hint,
    suffixText: suffix,
    helperText: helper,
    errorText: error,
    counterText: showCounter ? null : '',
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  );
}


/// Nom de champ avec la mention grise « Facultatif » juste en dessous.
class SellOptionalLabel extends StatelessWidget {
  const SellOptionalLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: sellTextBlue,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Facultatif',
            style: TextStyle(fontSize: 12, color: sellGrey),
          ),
        ],
      ),
    );
  }
}

/// Choix Oui / Non. Toucher le choix déjà sélectionné l'efface (non précisé).
class SellYesNoField extends StatelessWidget {
  const SellYesNoField({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final bool? value;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _YesNoButton(
            label: 'Oui',
            selected: value == true,
            onTap: () => onChanged(value == true ? null : true),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _YesNoButton(
            label: 'Non',
            selected: value == false,
            onTap: () => onChanged(value == false ? null : false),
          ),
        ),
      ],
    );
  }
}

class _YesNoButton extends StatelessWidget {
  const _YesNoButton({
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
        height: 48,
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

/// Champ « Précisez votre choix » affiché quand « Autre » est sélectionné.
class SellOtherDetailField extends StatelessWidget {
  const SellOtherDetailField({
    super.key,
    required this.initialValue,
    required this.onChanged,
  });
  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const SellFieldLabel('Précisez votre choix *'),
        TextFormField(
          initialValue: initialValue,
          maxLength: 100,
          textCapitalization: TextCapitalization.sentences,
          onChanged: onChanged,
          decoration: sellInputDecoration(),
        ),
      ],
    );
  }
}
