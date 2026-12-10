/// Kunlik qisqa eslatmalar (oyat va hadislarning ma'nosi, qisqa bayon).
class Wisdom {
  static const daily = [
    ('Albatta, Alloh sabr qiluvchilar bilandir.', 'Baqara, 153'),
    ('Albatta, qiyinchilik bilan birga yengillik bor.', 'Sharh, 6'),
    (
      'Alloh bir qavmning holatini, ular o\'zlarini o\'zgartirmagunlaricha o\'zgartirmaydi.',
      'Ra\'d, 11',
    ),
    ('Namoz fahsh va yomon ishlardan qaytaradi.', 'Ankabut, 45'),
    (
      'Allohning rahmatidan noumid bo\'lmang. U barcha gunohlarni kechiradi.',
      'Zumar, 53',
    ),
    (
      'Amallarning Allohga eng suyumlisi, oz bo\'lsa ham davomlisidir.',
      'Hadis, Buxoriy',
    ),
    (
      'Kuchli odam kurashda yenguvchi emas, g\'azab paytida o\'zini tutuvchidir.',
      'Hadis, Buxoriy',
    ),
    (
      'Ikki ne\'matda ko\'p odam aldanadi: sog\'liq va bo\'sh vaqt.',
      'Hadis, Buxoriy',
    ),
    ('Kimki Allohdan qo\'rqsa, U unga chiqish yo\'lini beradi.', 'Taloq, 2'),
    ('Meni eslang, Men ham sizni eslayman.', 'Baqara, 152'),
    ('Sadaqa molni kamaytirmaydi.', 'Hadis, Muslim'),
    (
      'Beshta narsadan oldin beshtasini g\'animat bil: yoshlikni qarilikdan oldin...',
      'Hadis, Hokim',
    ),
    ('Zinoga yaqinlashmanglar. Albatta, u fahsh ishdir.', 'Isro, 32'),
    ('Mo\'minlarga ayt: ko\'zlarini haromdan tiysinlar.', 'Nur, 30'),
  ];

  static (String, String) forDay(DateTime d) {
    final n = d.difference(DateTime(2024)).inDays;
    return daily[n % daily.length];
  }

  /// SOS ekranidagi qisqa jumlalar.
  static const sos = [
    'Bu xohish to\'lqin kabi. U ko\'tariladi va o\'tib ketadi. Faqat 10 daqiqa chidang.',
    'Siz hozir o\'zingizni yengyapsiz. Bu eng kuchli g\'alaba.',
    'Bir daqiqalik lazzat, bir kunlik pushaymonlik. Arziydimi?',
    'Alloh sizni ko\'rib turibdi va sabringizni qadrlaydi.',
    'Siz bu odatdan kattasiz. Siz uni tanlamaysiz.',
  ];
}
