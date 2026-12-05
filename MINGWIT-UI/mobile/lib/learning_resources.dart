import 'package:flutter/material.dart';
import 'store.dart';
import 'ui.dart';

typedef _Copy = ({String en, String tl});

enum _Lesson {
  bloom(
    (
      en: 'Recognizing a possible red tide',
      tl: 'Pagkilala sa posibleng red tide',
    ),
    (en: 'What is a harmful bloom?', tl: 'Ano ang mapaminsalang bloom?'),
    (
      en: 'Phytoplankton are tiny organisms that drift in water. When they multiply rapidly, some can produce toxins or otherwise harm people, aquatic organisms, and their surroundings. HABHub calls this a harmful algal bloom (HAB).',
      tl: 'Ang phytoplankton ay maliliit na organismong inaanod sa tubig. Kapag mabilis silang dumami, ang ilan ay maaaring lumikha ng lason o makapinsala sa tao, mga organismong nabubuhay sa tubig, at kapaligiran. Tinatawag ito ng HABHub na harmful algal bloom (HAB).',
    ),
    (
      en: 'A change in water color is something to document, not proof of a toxic bloom. For shellfish advisories, check the date and the exact area in the BFAR bulletin.',
      tl: 'Itala kung nagbago ang kulay ng tubig, pero hindi ito sapat na patunay na may lason. Para sa babala tungkol sa lamang-dagat na may kabibe, tingnan ang petsa at eksaktong lugar sa abiso ng BFAR.',
    ),
  ),
  observation(
    (
      en: 'Documenting a coastal observation',
      tl: 'Pagtatala ng obserbasyon sa baybayin',
    ),
    (en: 'How observations are used', tl: 'Paano ginagamit ang mga tala?'),
    (
      en: 'HABHub brings monitoring information together in its HAB Data Portal. Its models and forecasts are separate tools: an observation records what was seen, while a forecast estimates what might happen.',
      tl: 'Pinagsasama ng HABHub ang mga tala ng pagsubaybay sa HAB Data Portal. Iba ang mga modelo at pagtataya: inilalarawan ng tala ang nakita, samantalang tinataya ng modelo ang maaaring mangyari.',
    ),
    (
      en: 'In Mingwit, note the date, time, shoreline location, and what you actually saw. For example: “At 8 a.m., a brown patch was visible beside the pier.” Take a photo from a safe spot, without including faces. Leave the cause unconfirmed.',
      tl: 'Sa Mingwit, itala ang petsa, oras, bahagi ng baybayin, at mismong nakita. Halimbawa: “Alas-otso ng umaga, may bahaging kayumanggi ang tubig sa tabi ng pantalan.” Kunan ito mula sa ligtas na lugar at iwasang isama ang mga mukha. Huwag munang magbigay ng tiyak na sanhi.',
    ),
  ),
  coast(
    (
      en: 'Protecting the coast together',
      tl: 'Sama-samang pangangalaga sa baybayin',
    ),
    (en: 'Who is involved?', tl: 'Sino ang nakikilahok?'),
    (
      en: 'HABHub describes COASTS as a network linking coastal communities, researchers, and government agencies to reduce the impacts of harmful blooms. Local observations and scientific monitoring serve different, complementary roles.',
      tl: 'Ayon sa HABHub, pinag-uugnay ng COASTS ang mga pamayanan sa baybayin, mananaliksik, at ahensiya ng pamahalaan upang mabawasan ang pinsala ng mga bloom. Magkaiba ngunit magkatuwang ang pagmamasid ng komunidad at siyentipikong pagsubaybay.',
    ),
    (
      en: 'If you notice waste, a spill, or unusual water, report what you see from shore. Share the location rather than guessing the source. Use HABHub for monitoring context and the relevant agency bulletin for official guidance.',
      tl: 'Kung may nakitang basura, tagas, o kakaibang kulay ng tubig, mag-ulat mula sa pampang. Ibigay ang lokasyon sa halip na hulaan ang pinagmulan. Gamitin ang HABHub upang maunawaan ang mga tala, at basahin ang abiso ng kinauukulang ahensiya para sa opisyal na gabay.',
    ),
  );

  const _Lesson(this.title, this.question, this.explanation, this.application);
  final _Copy title, question, explanation, application;
}

List<Widget> learningResources(BuildContext context, bool english) => [
  for (final lesson in _Lesson.values)
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openLesson(context, lesson, english),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 64,
                    child: lesson == _Lesson.coast
                        ? Image.asset(
                            'assets/anilao.jpg',
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          )
                        : CustomPaint(painter: _LessonIllustration(lesson)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    english ? lesson.title.en : lesson.title.tl,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xff1b2e49),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
];

void _openLesson(BuildContext context, _Lesson lesson, bool english) {
  open(
    context,
    StatefulBuilder(
      builder: (context, update) {
        String copy(_Copy value) => english ? value.en : value.tl;
        return SheetPage(copy(lesson.title), [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.translate),
              onPressed: () => update(() => english = !english),
              label: Text(english ? 'Basahin sa Tagalog' : 'Read in English'),
            ),
          ),
          section(copy(lesson.question)),
          card(Text(copy(lesson.explanation))),
          section(english ? 'In practice' : 'Sa praktika'),
          card(Text(copy(lesson.application))),
          TextButton(
            onPressed: () => link(context, habhub),
            child: Text(
              english
                  ? 'Source: UP MSI · HABHub'
                  : 'Sanggunian: UP MSI · HABHub',
            ),
          ),
          if (lesson != _Lesson.observation)
            TextButton(
              onPressed: () => link(context, bfar),
              child: Text(
                english
                    ? 'BFAR shellfish bulletins'
                    : 'Mga abiso ng BFAR tungkol sa shellfish',
              ),
            ),
        ]);
      },
    ),
  );
}

// Offline thumbnail illustrations: a microscope field and a shoreline field note.
class _LessonIllustration extends CustomPainter {
  const _LessonIllustration(this.lesson);
  final _Lesson lesson;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final brush = Paint()..isAntiAlias = true;
    if (lesson == _Lesson.bloom) {
      canvas.drawColor(const Color(0xffd8ede4), BlendMode.src);
      for (final center in [
        const Offset(15, 19),
        const Offset(44, 35),
        const Offset(17, 54),
      ]) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-0.48);
        canvas.drawOval(
          const Rect.fromLTWH(-15, -7, 30, 14),
          brush..color = const Color(0xff407a70),
        );
        canvas.drawOval(
          const Rect.fromLTWH(-12, -5, 24, 10),
          brush..color = const Color(0xffb8d79b),
        );
        for (final x in [-7.0, 0.0, 7.0]) {
          canvas.drawCircle(
            Offset(x, 0),
            2,
            brush..color = const Color(0xff53857a),
          );
        }
        canvas.restore();
      }
    } else {
      canvas.drawColor(const Color(0xffbed7df), BlendMode.src);
      canvas.translate(32, 32);
      canvas.rotate(-0.12);
      canvas.drawRRect(
        RRect.fromLTRBR(-19, -24, 19, 24, const Radius.circular(4)),
        brush..color = const Color(0xfffff7df),
      );
      canvas.drawRect(
        const Rect.fromLTWH(-19, -24, 5, 48),
        brush..color = const Color(0xff926c4e),
      );
      for (final y in [-12.0, -5.0, 2.0, 9.0]) {
        canvas.drawLine(
          Offset(-9, y),
          Offset(10, y),
          brush
            ..color = const Color(0xff7194a5)
            ..strokeWidth = 2,
        );
      }
      canvas.drawLine(
        const Offset(3, 18),
        const Offset(23, -8),
        brush
          ..color = const Color(0xffbf8040)
          ..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(_LessonIllustration oldDelegate) =>
      oldDelegate.lesson != lesson;
}
