import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';
import 'store.dart';
import 'ui.dart';
import 'map.dart';

class ReportForm extends StatefulWidget {
  final CoastStore d;
  const ReportForm(this.d, {super.key});
  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  final desc = TextEditingController();
  String id = const Uuid().v4(),
      haz = 'WATER_POLLUTION',
      town = 'Mabini',
      error = '';
  LatLng pin = towns['Mabini']!;
  DateTime seen = DateTime.now();
  bool urgent = false, busy = false, showMap = false;
  String? photo;
  CoastStore get d => widget.d;
  String t(String f, String e) => d.t(f, e);
  @override
  void initState() {
    super.initState();
    restore();
  }

  @override
  void dispose() {
    desc.dispose();
    super.dispose();
  }

  Future<void> restore() async {
    try {
      final r = await d.draft();
      if (mounted && r != null)
        setState(() {
          id = r['id'];
          haz = r['hazard'];
          town = r['area'];
          pin = LatLng(r['lat'], r['lon']);
          seen = DateTime.parse(r['observedAt']).toLocal();
          urgent = r['urgent'];
          desc.text = r['description'];
          photo = r['photo'];
        });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  Future<void> time() async {
    final day = await showDatePicker(
      context: context,
      initialDate: seen,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (day == null || !mounted) return;
    final tm = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(seen),
    );
    if (tm != null && mounted)
      setState(
        () => seen = DateTime(day.year, day.month, day.day, tm.hour, tm.minute),
      );
  }

  Future<void> attach() async {
    try {
      final f = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 78,
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (bytes.length > 2000000)
        throw FormatException(
          t('Hanggang 2 MB ang larawan.', 'Choose a photo under 2 MB.'),
        );
      if (mounted) setState(() => photo = base64Encode(bytes));
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  Future<void> save(bool send) async {
    if (send &&
        (desc.text.trim().isEmpty ||
            seen.isAfter(DateTime.now().add(const Duration(minutes: 5))) ||
            const Distance().as(LengthUnit.Kilometer, towns[town]!, pin) >
                25)) {
      setState(
        () => error = t(
          'Suriin ang paglalarawan, petsa at pin sa mapa.',
          'Check the description, date, and pin within 25 km of the town.',
        ),
      );
      return;
    }
    final r = {
      'id': id,
      'hazard': haz,
      'area': town,
      'lat': pin.latitude,
      'lon': pin.longitude,
      'description': desc.text.trim(),
      'observedAt': seen.toUtc().toIso8601String(),
      'urgent': urgent,
      'photo': photo,
    };
    setState(() {
      busy = true;
      error = '';
    });
    try {
      if (send) {
        await d.submit(r);
      } else {
        await d.saveDraft(r);
      }
      if (mounted) {
        notice(
          context,
          send
              ? t('Naipadala para sa pagsusuri.', 'Submitted for review.')
              : t(
                  'Naka-save ang draft sa device.',
                  'Draft saved on this device.',
                ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => SheetPage(t('Mag-ulat', 'Send a report'), [
    heading(t('Ano ang nakita mo?', 'What did you observe?')),
    DropdownButtonFormField(
      initialValue: haz,
      key: ValueKey(haz),
      isExpanded: true,
      decoration: InputDecoration(
        labelText: t('Uri ng panganib', 'Hazard type'),
      ),
      items: [
        for (final k in hazards.keys)
          DropdownMenuItem(value: k, child: Text(d.category(k))),
      ],
      onChanged: (v) => setState(() => haz = v!),
    ),
    const SizedBox(height: 12),
    DropdownButtonFormField(
      initialValue: town,
      key: ValueKey(town),
      isExpanded: true,
      decoration: InputDecoration(
        labelText: t('Bayang baybayin', 'Coastal town'),
      ),
      items: [
        for (final k in towns.keys) DropdownMenuItem(value: k, child: Text(k)),
      ],
      onChanged: (v) => setState(() {
        town = v!;
        pin = towns[town]!;
      }),
    ),
    TextButton.icon(
      onPressed: () => setState(() => showMap = !showMap),
      icon: const Icon(Icons.pin_drop),
      label: Text(
        '${t("Ituro sa mapa", "Set map pin")} · ${pin.latitude.toStringAsFixed(3)}, ${pin.longitude.toStringAsFixed(3)}',
      ),
    ),
    if (showMap)
      CoastMap(
        d,
        key: ValueKey(town),
        selected: pin,
        pick: (p) => setState(() => pin = p),
      ),
    Text(
      t(
        'Tinatayang lokasyon ang unang pin. Ilipat sa lugar ng obserbasyon.',
        'The starting pin is approximate. Move it to the observation site.',
      ),
      style: const TextStyle(fontSize: 12),
    ),
    const SizedBox(height: 12),
    TextField(
      controller: desc,
      maxLines: 3,
      maxLength: 1200,
      decoration: InputDecoration(labelText: t('Paglalarawan', 'Description')),
    ),
    tile(
      t('Oras ng obserbasyon', 'Observation time'),
      Icons.schedule,
      time,
      sub: stamp(seen.toIso8601String()),
    ),
    OutlinedButton.icon(
      onPressed: attach,
      icon: const Icon(Icons.add_a_photo_outlined),
      label: Text(
        photo == null
            ? t('Magdagdag ng larawan', 'Attach a photo')
            : t('Palitan ang larawan', 'Replace photo'),
      ),
    ),
    if (photo != null)
      TextButton(
        onPressed: () => setState(() => photo = null),
        child: Text(t('Alisin ang larawan', 'Remove photo')),
      ),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(t('Kailangang suriin agad', 'Needs urgent review')),
      value: urgent,
      onChanged: (v) => setState(() => urgent = v),
    ),
    if (error.isNotEmpty)
      Text(error, style: const TextStyle(color: Colors.red)),
    FilledButton(
      onPressed: busy ? null : () => save(true),
      child: Text(t('Ipadala ang ulat', 'Submit report')),
    ),
    TextButton(
      onPressed: busy ? null : () => save(false),
      child: Text(t('I-save ang draft', 'Save draft')),
    ),
  ]);
}
