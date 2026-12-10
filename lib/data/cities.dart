class City {
  const City(this.id, this.name, this.lat, this.lng);
  final String id;
  final String name;
  final double lat;
  final double lng;

  static const all = [
    City('tashkent', 'Toshkent', 41.2995, 69.2401),
    City('andijan', 'Andijon', 40.7821, 72.3442),
    City('namangan', 'Namangan', 40.9983, 71.6726),
    City('fergana', 'Farg\'ona', 40.3894, 71.7843),
    City('kokand', 'Qo\'qon', 40.5286, 70.9425),
    City('samarkand', 'Samarqand', 39.6542, 66.9597),
    City('bukhara', 'Buxoro', 39.7681, 64.4556),
    City('navoi', 'Navoiy', 40.0844, 65.3792),
    City('jizzakh', 'Jizzax', 40.1158, 67.8422),
    City('gulistan', 'Guliston', 40.4897, 68.7842),
    City('karshi', 'Qarshi', 38.8606, 65.7891),
    City('termez', 'Termiz', 37.2242, 67.2783),
    City('urgench', 'Urganch', 41.5500, 60.6333),
    City('khiva', 'Xiva', 41.3783, 60.3639),
    City('nukus', 'Nukus', 42.4600, 59.6100),
    City('angren', 'Angren', 41.0167, 70.1436),
    City('chirchiq', 'Chirchiq', 41.4689, 69.5822),
    City('shahrisabz', 'Shahrisabz', 39.0578, 66.8342),
    City('margilan', 'Marg\'ilon', 40.4711, 71.7247),
    City('zarafshan', 'Zarafshon', 41.5744, 64.2003),
  ];

  static City byId(String id) =>
      all.firstWhere((e) => e.id == id, orElse: () => all.first);
}
