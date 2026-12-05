import 'package:flutter/material.dart';
import 'store.dart';
import 'ui.dart';

class ReviewPage extends StatefulWidget {
  final CoastStore d;
  final Json r;
  final bool allowReview, allowPhoto;
  const ReviewPage(
    this.d,
    this.r, {
    this.allowReview = false,
    this.allowPhoto = false,
    super.key,
  });
  @override
  State<ReviewPage> createState() => _ReviewState();
}

class _ReviewState extends State<ReviewPage> {
  final note = TextEditingController(),
      url = TextEditingController(),
      oxygen = TextEditingController();
  DateTime? date;
  String choice = 'REVIEWED', error = '';
  bool busy = false;
  CoastStore get d => widget.d;
  Json get r => widget.r;
  String t(String f, String e) => d.t(f, e);
  @override
  void dispose() {
    note.dispose();
    url.dispose();
    oxygen.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final verified = choice == 'OFFICIAL_SOURCE';
    final num = verified && r['hazard'] == 'RED_TIDE' ? oxygen.text.trim() : '';
    final value = double.tryParse(num);
    if (note.text.trim().isEmpty ||
        verified && (!official(url.text.trim()) || date == null) ||
        num.isNotEmpty && (value == null || !value.isFinite || value < 0)) {
      setState(
        () => error = t(
          'Tingnan ang tala, petsa, opisyal na link at sukat.',
          'Check the review note, bulletin date, official URL and measurement.',
        ),
      );
      return;
    }
    setState(() => busy = true);
    try {
      await d.decide(r, {
        'version': r['version'],
        'status': choice,
        'note': note.text.trim(),
        'source': verified ? url.text.trim() : null,
        'sourceDate': verified
            ? date!.toIso8601String().split('T').first
            : null,
        'dissolvedOxygen': value,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(
    BuildContext c,
  ) => SheetPage(t('Detalye ng ulat', 'Report details'), [
    pill(d.status(r['status'])),
    heading(d.category(r['hazard'])),
    Text('${r["area"]} · Batangas'),
    const SizedBox(height: 12),
    card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r['description']),
          const Divider(),
          Text(stamp(r['observedAt'])),
          Text('${r["lat"]}, ${r["lon"]}'),
        ],
      ),
    ),
    if (r['priority'] == true)
      pill(t('Prayoridad sa pagsusuri', 'Priority review')),
    if (r['note'] != null) card(Text(r['note'])),
    if (r['source'] != null)
      TextButton(
        onPressed: () => link(c, r['source']),
        child: Text(
          '${t("Opisyal na sanggunian", "Official source")} · ${r["sourceDate"]}',
        ),
      ),
    if (r['hazard'] == 'RED_TIDE')
      info(
        r['dissolvedOxygen'] == null
            ? t(
                'Dissolved oxygen: walang nakalakip na sukat.',
                'Dissolved oxygen: no sourced reading attached.',
              )
            : 'Dissolved oxygen: ${r["dissolvedOxygen"]} mg/L',
        Icons.water_drop_outlined,
      ),
    if (widget.allowPhoto && r['hasPhoto'] == true)
      OutlinedButton(
        onPressed: () async {
          try {
            final bytes = await d.photo(r);
            if (bytes != null && c.mounted)
              await showDialog(
                context: c,
                builder: (ctx) => AlertDialog(
                  content: Image.memory(bytes),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(t('Isara', 'Close')),
                    ),
                  ],
                ),
              );
          } catch (e) {
            if (c.mounted) notice(c, e.toString());
          }
        },
        child: Text(t('Tingnan ang larawan', 'View evidence photo')),
      ),
    if (widget.allowReview) ...[
      section(t('Desisyon ng tagasuri', 'Reviewer decision')),
      DropdownButtonFormField(
        isExpanded: true,
        initialValue: choice,
        items: [
          for (final k in ['REVIEWED', 'OFFICIAL_SOURCE', 'DISMISSED'])
            DropdownMenuItem(value: k, child: Text(d.status(k))),
        ],
        onChanged: (v) => setState(() => choice = v!),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: note,
        maxLength: 750,
        decoration: InputDecoration(
          labelText: t('Batayan ng desisyon', 'Reason for decision'),
        ),
      ),
      if (choice == 'OFFICIAL_SOURCE') ...[
        TextField(
          controller: url,
          decoration: InputDecoration(
            labelText: t(
              'Link ng opisyal na bulletin',
              'Direct official bulletin URL',
            ),
          ),
        ),
        if (r['hazard'] == 'RED_TIDE')
          TextField(
            controller: oxygen,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: t(
                'Oxygen (mg/L), kung may sukat',
                'Sourced oxygen (mg/L), optional',
              ),
            ),
          ),
        TextButton(
          onPressed: () async {
            final v = await showDatePicker(
              context: c,
              initialDate: DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
            );
            if (v != null && mounted) setState(() => date = v);
          },
          child: Text(
            date?.toIso8601String().split('T').first ??
                t('Petsa ng bulletin', 'Bulletin date'),
          ),
        ),
      ],
      if (error.isNotEmpty)
        Text(error, style: const TextStyle(color: Colors.red)),
      FilledButton(
        onPressed: busy ? null : save,
        child: Text(t('I-save ang desisyon', 'Save decision')),
      ),
    ],
  ]);
}

class PublishPage extends StatefulWidget {
  final CoastStore d;
  const PublishPage(this.d, {super.key});
  @override
  State<PublishPage> createState() => _PublishState();
}

class _PublishState extends State<PublishPage> {
  String area = 'Mabini', error = '';
  final title = TextEditingController(),
      body = TextEditingController(),
      url = TextEditingController();
  DateTime? date;
  bool busy = false;
  @override
  void dispose() {
    title.dispose();
    body.dispose();
    url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final t = widget.d.t;
    return SheetPage(t('Maglathala ng abiso', 'Publish advisory'), [
      DropdownButtonFormField(
        initialValue: area,
        items: [
          for (final town in towns.keys)
            DropdownMenuItem(value: town, child: Text(town)),
        ],
        onChanged: (v) => setState(() => area = v!),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: title,
        maxLength: 120,
        decoration: InputDecoration(labelText: t('Pamagat', 'Title')),
      ),
      TextField(
        controller: body,
        maxLength: 1500,
        maxLines: 3,
        decoration: InputDecoration(labelText: t('Nilalaman', 'Advisory text')),
      ),
      TextField(
        controller: url,
        decoration: InputDecoration(
          labelText: t('Link ng opisyal na bulletin', 'Official bulletin URL'),
        ),
      ),
      TextButton(
        onPressed: () async {
          final v = await showDatePicker(
            context: c,
            initialDate: DateTime.now(),
            firstDate: DateTime(2000),
            lastDate: DateTime.now(),
          );
          if (v != null && mounted) setState(() => date = v);
        },
        child: Text(
          date?.toIso8601String().split('T').first ??
              t('Petsa ng bulletin', 'Bulletin date'),
        ),
      ),
      if (error.isNotEmpty)
        Text(error, style: const TextStyle(color: Colors.red)),
      FilledButton(
        onPressed: busy
            ? null
            : () async {
                if (title.text.trim().isEmpty ||
                    body.text.trim().isEmpty ||
                    date == null ||
                    !official(url.text.trim())) {
                  setState(
                    () => error = t(
                      'Kumpletuhin ang mga field at opisyal na link.',
                      'Complete all fields and use an official HTTPS URL.',
                    ),
                  );
                  return;
                }
                setState(() => busy = true);
                try {
                  await widget.d.publish({
                    'area': area,
                    'title': title.text.trim(),
                    'body': body.text.trim(),
                    'source': url.text.trim(),
                    'sourceDate': date!.toIso8601String().split('T').first,
                  });
                  if (c.mounted) Navigator.pop(c);
                } catch (e) {
                  if (mounted) setState(() => error = e.toString());
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(t('Ilathala', 'Publish')),
      ),
    ]);
  }
}
