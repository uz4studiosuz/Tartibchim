import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import 'blocker_screen.dart';

/// Telefonni himoyalash bo'yicha qisqa qo'llanma.
class ProtectScreen extends StatelessWidget {
  const ProtectScreen({super.key});

  static const dns = 'adult-filter-dns.cleanbrowsing.org';

  @override
  Widget build(BuildContext context) {
    final c = context.c;

    Widget step(int n, String text) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPad, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Text(
              '$n',
              style: T.callout.copyWith(
                color: c.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: T.callout.copyWith(color: c.label, height: 1.35),
            ),
          ),
        ],
      ),
    );

    return SubPage(
      title: 'Himoya',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad + 4, 4, kPad + 4, 24),
          child: Text(
            'Iroda charchaydi, to\'siq charchamaydi. Yomon kontentga yo\'lni oldindan yoping, '
            'shunda zaif paytingizda ham himoyada bo\'lasiz.',
            style: T.callout.copyWith(color: c.secondary, height: 1.4),
          ),
        ),
        Section(
          header: 'Eng kuchli to\'siq',
          footer: 'Instagram, YouTube, TikTok, Telegram va brauzerlarni muddatga butunlay yopish.',
          children: [
            Cell(
              leading: Icon(Icons.block_rounded, color: c.danger, size: 22),
              title: 'Ilovalarni bloklash',
              chevron: true,
              onTap: () => openBlocker(context),
            ),
          ],
        ),
        Section(
          header: '1. Butun telefonga filtr (Shaxsiy DNS)',
          footer:
              'Bu bepul filtr barcha ilova va brauzerlarda kattalar uchun saytlarni yopadi. '
              'Sozlamalar nomi telefon modeliga qarab biroz farq qilishi mumkin.',
          children: [
            step(
              1,
              'Sozlamalar → Tarmoq va internet (yoki Ulanishlar) → Shaxsiy DNS',
            ),
            step(2, '«Shaxsiy DNS provayderi nomi» ni tanlang'),
            step(3, 'Quyidagi manzilni kiriting va saqlang'),
            Cell(
              title: dns,
              trailing: Text(
                'Nusxa',
                style: T.subhead.copyWith(color: c.accent),
              ),
              onTap: () {
                Clipboard.setData(const ClipboardData(text: dns));
                toast(context, 'Nusxa olindi');
              },
            ),
          ],
        ),
        Section(
          header: '2. Uyqu rejimi',
          footer:
              'Kechasi ekran kulrang bo\'lib, bildirishnomalar o\'chadi. Telefon qiziqarsiz bo\'ladi.',
          children: [
            step(1, 'Sozlamalar → Raqamli farovonlik (Digital Wellbeing)'),
            step(2, 'Uyqu rejimi (Bedtime mode) → 23:00 dan 05:00 gacha'),
            step(3, 'Kulrang ekran va «Bezovta qilinmasin» ni yoqing'),
          ],
        ),
        Section(
          header: '3. Oddiy qoidalar',
          children: const [
            _Rule(
              Icons.bed_outlined,
              'Telefon yotoqxonada emas',
              'Kechasi boshqa xonada quvvatlansin. Uyg\'otish uchun oddiy soat oling.',
            ),
            _Rule(
              Icons.people_outline_rounded,
              'Yolg\'iz qolmang',
              'Xavfli paytlarda (tun, zerikish) odamlar orasida bo\'ling yoki eshikni ochiq qoldiring.',
            ),
            _Rule(
              Icons.visibility_off_outlined,
              'Lentani tozalang',
              'Ijtimoiy tarmoqlarda shubhali sahifalardan obunani bekor qiling. Shortsni cheklang.',
            ),
            _Rule(
              Icons.favorite_border_rounded,
              'Oilaga yaqin bo\'ling',
              'Halol yo\'l eng kuchli himoya. Ayolingiz bilan ko\'proq vaqt o\'tkazing.',
            ),
            _Rule(
              Icons.water_drop_outlined,
              'Ro\'za tuting',
              'Dushanba va payshanba ro\'zasi nafsni jilovlaydi.',
            ),
          ],
        ),
        Section(
          header: '4. Yordam so\'rash',
          children: const [
            _Rule(
              Icons.forum_outlined,
              'Yolg\'iz kurashmang',
              'Agar o\'zingiz uddalay olmayotgan bo\'lsangiz, psixolog yoki ishonchli imom bilan gaplashing. Bu zaiflik emas, kuch belgisi.',
            ),
          ],
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.icon, this.title, this.text);
  final IconData icon;
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Cell(leading: Glyph(icon), title: title, subtitle: text);
  }
}
