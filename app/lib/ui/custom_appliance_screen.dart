import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../config.dart' show customHeavyMinutesEnabled, newLookEnabled;
import '../core/day_plan.dart' show TimerKind;
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'setup_fields.dart';
import 'theme.dart';
import 'whole_words.dart';
import 'content_width.dart';
import 'adaptive.dart';
import 'app_icon.dart';
import 'modal_motion.dart';

/// Adds or changes one of the user's own appliances. Returns the appliance
/// on "Opslaan", or null when cancelled.
class CustomApplianceScreen extends StatefulWidget {
  final CustomAppliance appliance;
  final bool isNew;
  const CustomApplianceScreen(
      {super.key, required this.appliance, required this.isNew});

  @override
  State<CustomApplianceScreen> createState() => _CustomApplianceScreenState();
}

class _CustomApplianceScreenState extends State<CustomApplianceScreen> {
  late CustomAppliance _a = widget.appliance;
  late final _name = TextEditingController(text: widget.appliance.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Ready-made examples ([customApplianceExamples]).
  List<(String, CustomAppliance)> get _examples =>
      customApplianceExamples(_a.id);

  /// The user wrote a name: not empty, and not an example's.
  bool get _nameTyped {
    final n = CustomAppliance.cleanName(_name.text);
    return n.isNotEmpty && !_examples.any((e) => e.$2.name == n);
  }

  bool get _valid => CustomAppliance.cleanName(_name.text).isNotEmpty;

  // Group J (94): the name as every text will show it (no line breaks or
  // direction characters from a paste).
  CustomAppliance get _result =>
      _a.copyWith(name: CustomAppliance.cleanName(_name.text));

  /// Something was changed since the form opened.
  bool get _dirty =>
      jsonEncode(_result.toJson()) != jsonEncode(widget.appliance.toJson());

  /// The back gesture with changes: keep or discard them, never silently
  /// lose them (review of 25 October 2026).
  Future<void> _onBack() async {
    final keep = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (context) => AlertDialog.adaptive(
        content: Text(S.wijzigingenBewaren),
        actions: [
          dialogAction(context,
              label: S.weggooien,
              onPressed: () => Navigator.pop(context, false)),
          dialogAction(context,
              label: S.opslaan,
              primary: true,
              onPressed: _valid ? () => Navigator.pop(context, true) : null),
        ],
      ),
    );
    if (!mounted || keep == null) return;
    Navigator.pop(context, keep ? _result : null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    void save() => Navigator.pop(context, _result);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
      appBar: ContentAppBar(AppBar(
        title: appBarTitle(widget.isNew
            ? S.eigenApparaatToevoegen
            : S.eigenApparaatAanpassen),
      )),
      // One way to save, always in reach at the bottom: above the
      // keyboard while a field is being typed in (Android 15 edge to edge).
      bottomNavigationBar: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                onPressed: _valid ? save : null,
                child: Text(S.opslaan, textAlign: TextAlign.center),
              ),
              // Why "Opslaan" is still grey.
              if (!_valid)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(S.naamNodig,
                      textAlign: TextAlign.center, style: small),
                ),
            ],
          ),
        ),
      )),
      body: ContentWidth(child: PlainSliders(
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (widget.isNew) ...[
            QuestionText(S.eigenVoorbeelden),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (label, example) in _examples)
                  ActionChip(
                    avatar: ExcludeSemantics(
                        child: AppIcon(exampleIcon(label), size: 18)),
                    label: ChipText(label),
                    onPressed: () => setState(() {
                      _a = example;
                      // An own name ("Fiets van Sam") stays; the example
                      // gives the watts and hours.
                      if (!_nameTyped) _name.text = example.name;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 24),
          ],
          // Review 6, §12.9 (R3-E): the field's name above it, as
          // everywhere.
          LabelAbove(
            label: S.eigenNaam,
            child: TextField(
            controller: _name,
            maxLength: CustomAppliance.maxNameLength,
            textCapitalization: TextCapitalization.sentences,
            // 14 Dec 2026: a tap beside the field closes the keyboard, so
            // it does not keep covering the watts and hours below.
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            decoration: InputDecoration(
              // In whole words: cut with large letters, an example says
              // nothing.
              hint: WholeWords(
                  child: Text(S.eigenNaamHint,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant))),
              maintainHintSize: false,
            ),
            onChanged: (_) => setState(() {}),
          ),
          ),
          const SizedBox(height: 12),
          // The value large between − and +; the slider under it for big
          // jumps (steps of 50 W).
          QuestionText(S.eigenVermogen),
          ValueStepper(
            text: S.watt(_a.watt),
            // F6 (verbeteringen ronde 2): the unit in the user's language
            // too, as the minutes below (a screen reader read "W").
            minusTip: '−${S.watt(50)}',
            plusTip: '+${S.watt(50)}',
            onMinus: _a.watt > CustomAppliance.minWatt
                ? () => setState(() => _a = _a.copyWith(watt: _a.watt - 50))
                : null,
            onPlus: _a.watt < CustomAppliance.maxWatt
                ? () => setState(() => _a = _a.copyWith(watt: _a.watt + 50))
                : null,
          ),
          Slider(
            value: _a.watt.toDouble(),
            min: CustomAppliance.minWatt.toDouble(),
            max: CustomAppliance.maxWatt.toDouble(),
            divisions:
                (CustomAppliance.maxWatt - CustomAppliance.minWatt) ~/ 50,
            semanticFormatterCallback: (v) =>
                S.watt((v / 50).round() * 50),
            onChanged: (v) =>
                setState(() => _a = _a.copyWith(watt: (v / 50).round() * 50)),
          ),
          const SizedBox(height: 12),
          QuestionText(S.eigenDuur),
          ValueStepper(
            text: S.duurKort(_a.minutes),
            // update 4 (a50 #37): the unit in the user's language.
            minusTip: '−${S.duurKort(15)}',
            plusTip: '+${S.duurKort(15)}',
            onMinus: _a.minutes > CustomAppliance.minMinutes
                ? () => setState(
                    () => _a = _a.copyWith(minutes: _a.minutes - 15))
                : null,
            onPlus: _a.minutes < CustomAppliance.maxMinutes
                ? () => setState(
                    () => _a = _a.copyWith(minutes: _a.minutes + 15))
                : null,
          ),
          Slider(
            value: _a.minutes.toDouble(),
            min: CustomAppliance.minMinutes.toDouble(),
            max: CustomAppliance.maxMinutes.toDouble(),
            divisions: (CustomAppliance.maxMinutes -
                    CustomAppliance.minMinutes) ~/
                15,
            semanticFormatterCallback: (v) =>
                S.duurKort((v / 15).round() * 15),
            onChanged: (v) => setState(
                () => _a = _a.copyWith(minutes: (v / 15).round() * 15)),
          ),
          const SizedBox(height: 12),
          QuestionText(S.eigenPiekVraag),
          const SizedBox(height: 8),
          Choices<bool>(
            choices: [
              (S.eigenPiekGelijk, false),
              (S.eigenPiekBegin, true),
            ],
            selected: _a.heavyAtStart,
            onSelected: (heavy) =>
                setState(() => _a = _a.copyWith(heavyAtStart: heavy)),
          ),
          // kCustomHeavyMinutes: how long the heavy part lasts.
          if (customHeavyMinutesEnabled && _a.heavyAtStart) ...[
            const SizedBox(height: 12),
            QuestionText(S.eigenPiekDuur),
            ValueStepper(
              text: S.duurKort(_a.heavyPart),
              minusTip: '−${S.duurKort(15)}',
              plusTip: '+${S.duurKort(15)}',
              onMinus: _a.heavyPart > CustomAppliance.minMinutes
                  ? () => setState(() =>
                      _a = _a.copyWith(heavyMinutes: _a.heavyPart - 15))
                  : null,
              onPlus: _a.heavyPart < _a.minutes
                  ? () => setState(() =>
                      _a = _a.copyWith(heavyMinutes: _a.heavyPart + 15))
                  : null,
            ),
          ],
          const SizedBox(height: 24),
          TimerFields(
            question: S.eigenTimerVraag,
            kind: _a.timerKind,
            maxAheadHours: _a.maxAheadHours,
            onKind: (k) => setState(() => _a = _a.copyWith(timerKind: k)),
            onMaxAhead: (h) =>
                setState(() => _a = _a.copyWith(maxAheadHours: h)),
            stepMinutes: _a.timerStepMinutes,
            onStep: (m) =>
                setState(() => _a = _a.copyWith(timerStepMinutes: m)),
            // Fixer 14 (r37): for the line when the reach is too short.
            programMinutes: _a.minutes,
          ),
          const SizedBox(height: 24),
          QuestionText(S.eigenWegVraag),
          const SizedBox(height: 8),
          // 14 Dec 2026: the same big choices as the other questions on
          // this screen (they were two small chips). BACKLOG-UI (review 6,
          // §12.13, kNewLook): one order everywhere, "Ja · Nee".
          Choices<bool>(
            choices: newLookEnabled
                ? [(S.ja, true), (S.nee, false)]
                : [(S.nee, false), (S.ja, true)],
            selected: _a.mayRunAway,
            onSelected: (away) =>
                setState(() => _a = _a.copyWith(mayRunAway: away)),
          ),
          // R3-D (review 6, §4.10): what "Nee" does to the plan.
          if (!_a.mayRunAway) ...[
            const SizedBox(height: 4),
            // Fixer 15 (review 40): the planner treats "Nee" as the
            // built-ins' "Alleen als er iemand thuis is" (both are
            // needsSomeoneHome): on a day out it waits for the
            // homecoming. Same text as there.
            Text(S.thuisAlleenAan,
                key: const ValueKey('eigen_alleen_thuis'),
                style: Theme.of(context).textTheme.bodyMedium),
          ],
          const SizedBox(height: 4),
          Text(S.brandveilig, style: small),
          const SizedBox(height: 12),
          // London Fire Brigade's charging advice.
          Text(S.accuVeilig,
              key: const ValueKey('eigen_accu_veilig'), style: small),
          const SizedBox(height: 12),
          Text(S.eigenNietVoor, style: small),
          // Removing: apart from saving, in the colour of a loss.
          if (!widget.isNew) ...[
            const Divider(height: 48),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: startEdgeLink(TextButton.styleFrom(
                    foregroundColor: SunColors.of(context).bad)),
                icon: const AppIcon(Icons.delete_outline),
                label: Text(S.weghalen),
                onPressed: () => Navigator.pop(context, const _Removed()),
              ),
            ),
          ],
        ],
      ),
      )),
    ),
    );
  }
}

/// Returned when the user removes the appliance.
class _Removed {
  const _Removed();
}

/// Opens the form. Returns the saved appliance, [removedAppliance] when it
/// was removed, or null when cancelled.
Future<Object?> editCustomAppliance(BuildContext context,
        {required CustomAppliance appliance, required bool isNew}) =>
    Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CustomApplianceScreen(appliance: appliance, isNew: isNew),
      ),
    );

/// True for the result of a removal.
bool isRemoved(Object? result) => result is _Removed;

/// Ready-made examples for the own appliance [id], rounded to the form's
/// steps (50 W, 15 min). Sources per example: internal notes
/// presets-2026-11.md (r4-m5, review 4 #45). The heat-pump water heater
/// is not here: it is the boiler (Settings, BoilerKind.heatPump).
///
/// u1plan (dim 22): each one is a fresh appliance with every other field
/// at its default; they were copies of the form, so a timer or "mag
/// draaien als niemand thuis is" of the example tapped before stayed.
List<(String, CustomAppliance)> customApplianceExamples(String id) => [
        (
          // A 4 A charger on a 36 V battery: about 150 W while it charges
          // at full current; a 500 Wh battery full in about 4.5 h (Bosch,
          // https://www.bosch-ebike.com/za/products/charger). The current
          // drops near the end, so the kWh stay on the high side.
          S.voorbeeldEbike,
          CustomAppliance(
              id: id,
              name: S.voorbeeldEbike,
              watt: 150,
              minutes: 270,
              heavyAtStart: false,
              mayRunAway: false),
        ),
        (
          // Pool filter pump 0.75-1.5 kW (Government of South Australia,
          // https://www.sa.gov.au/topics/energy-and-environment/using-saving-energy/swimming-pools-and-spas);
          // 8-10 h a day in summer, 4-6 h in winter for a single-speed
          // pump (Clark Rubber, https://www.clarkrubber.com.au/blog/how-long-should-i-run-my-pool-pump-for).
          // 8 h is the form's longest run.
          // r5-b (review 5, §2.10): a pump runs on its own, from a timer
          // set ahead; without one, 8 hours between 07:00 and 22:00 always
          // touch a dear block and the pump fell out of the price plan.
          S.voorbeeldZwembadpomp,
          CustomAppliance(
              id: id,
              name: S.voorbeeldZwembadpomp,
              watt: 1000,
              minutes: 480,
              heavyAtStart: false,
              timerKind: TimerKind.startIn,
              maxAheadHours: 24,
              mayRunAway: true),
        ),
        (
          // Compressor dehumidifier: 150 W (10-12 l), 220 W (20 l), 270 W
          // (25 l) as the most to look for; laundry mode stops after six
          // hours (Meaco's buying guide,
          // https://cdn.shopify.com/s/files/1/0371/8378/3043/files/Guide_2_-_Meaco_s_dehumidifier_buying_guide.pdf).
          S.voorbeeldOntvochtiger,
          CustomAppliance(
              id: id,
              name: S.voorbeeldOntvochtiger,
              watt: 250,
              minutes: 360,
              heavyAtStart: false,
              // R3-D (review 6, §4.10): made to run on its own; with
              // "Nee" it fell out of the plan of a home nobody is in.
              mayRunAway: true),
        ),
        (
          // 0.35 kWh for a 750 g loaf (Krups KX7000 manual); 0.3246 kWh in
          // 3.5 h measured with a meter (sustainablecommunitiessa.org.au).
          // It heats in bursts: 100 W is the average, not the rating.
          // The timer counts to the end, up to 13 h (Panasonic SD-YD250).
          S.voorbeeldBroodbakmachine,
          CustomAppliance(
              id: id,
              name: S.voorbeeldBroodbakmachine,
              watt: 100,
              minutes: 210,
              heavyAtStart: false,
              timerKind: TimerKind.readyIn,
              timerStepMinutes: 30,
              mayRunAway: false),
        ),
        (
          // 1.17 kWh in 8 h measured with a meter
          // (https://rvelectricity.substack.com/p/slow-cooker-energy-usage).
          S.voorbeeldSlowcooker,
          CustomAppliance(
              id: id,
              name: S.voorbeeldSlowcooker,
              watt: 150,
              minutes: 480,
              heavyAtStart: false,
              mayRunAway: false),
        ),
        (
          // Rated input 930 to 950 W (De'Longhi PACAN112 and PACEL98).
          // It can use less when the room is cool, never more. 4 hours is
          // an own choice: a warm afternoon.
          S.voorbeeldAirco,
          CustomAppliance(
              id: id,
              name: S.voorbeeldAirco,
              watt: 950,
              minutes: 240,
              heavyAtStart: false,
              mayRunAway: false),
        ),
        (
          // EU label, washing and drying together at the rated load, eight
          // models: 2.06 to 3.64 kWh, the middle 3.06 kWh in about 7:35 h
          // (EPREL 1875622, 1304892, 1538300, 1564956, 1647497, 333467).
          S.voorbeeldWasDroog,
          CustomAppliance(
              id: id,
              name: S.voorbeeldWasDroog,
              watt: 400,
              minutes: 450,
              heavyAtStart: false,
              mayRunAway: false),
        ),
        (
          // 275 Wh battery full in about 5 h (Xiaomi Electric Scooter 4,
          // https://www.mi.com/global/product/xiaomi-electric-scooter-4/specs/).
          S.voorbeeldStep,
          CustomAppliance(
              id: id,
              name: S.voorbeeldStep,
              watt: 50,
              minutes: 330,
              heavyAtStart: false,
              mayRunAway: false),
        ),
        (
          // 3.6 kWh from the socket for a full 3.5 kWh battery with a 650 W
          // charger (TVS iQube,
          // https://www.tvsmotor.com/electric-scooters/tvs-iqube/faq).
          S.voorbeeldScooter,
          CustomAppliance(
              id: id,
              name: S.voorbeeldScooter,
              watt: 650,
              minutes: 330,
              heavyAtStart: false,
              mayRunAway: false),
        ),
      ];

/// The icon of the example named [label], next to its name on the chip.
IconData exampleIcon(String label) => {
      S.voorbeeldEbike: Symbols.electric_bike,
      S.voorbeeldZwembadpomp: Symbols.pool,
      S.voorbeeldOntvochtiger: Symbols.humidity_percentage,
      S.voorbeeldBroodbakmachine: Symbols.bakery_dining,
      S.voorbeeldSlowcooker: Symbols.skillet,
      S.voorbeeldAirco: Symbols.mode_cool,
      S.voorbeeldWasDroog: Symbols.local_laundry_service,
      S.voorbeeldStep: Symbols.electric_scooter,
      S.voorbeeldScooter: Symbols.electric_moped,
    }[label] ??
    Symbols.power;
