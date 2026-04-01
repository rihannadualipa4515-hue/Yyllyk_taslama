import '../models/person.dart';

String buildBirthdayNotificationBody(Person person) {
  return 'Salam! Şu gün siziň ${person.safeRelationship.toLowerCase()} ${person.name}-iň doglan güni. Gutlaň!';
}

String buildBirthdaySms(Person person) {
  final rel = person.safeRelationship.trim().toLowerCase();
  if (rel == 'maşgala') {
    return 'Doglan günüň gutly bolsun, ${person.name}! Maşgalamyzda bolup bereniň üçin örän minnetdar. Söýgi, saglyk we ajaýyp ýyl arzuw edýärin.';
  }
  if (rel == 'işdeş') {
    return 'Doglan günüň gutly bolsun, ${person.name}! Size gowy gün we ajaýyp ýyl arzuw edýärin. Baýramyňyzy lezzetde geçiriň!';
  }
  if (rel == 'dost') {
    return 'Doglan günüň gutly bolsun, ${person.name}! Günüň şatlyk, gülki we halaýan zatlaryň bilen doly bolsun.';
  }
  if (rel == 'başga') {
    return 'Doglan günüň gutly bolsun, ${person.name}! Size şat gün we ajaýyp ýyl arzuw edýärin.';
  }
  return 'Doglan günüň gutly bolsun, ${person.name}! Size saglyk, şatlyk we hemişe owadan pursatlar arzuw edýärin.';
}

String buildReminderBody(Person person, {required String whenLabel}) {
  return 'Ýatlatma: ${person.name}-iň doglan güni $whenLabel.';
}
