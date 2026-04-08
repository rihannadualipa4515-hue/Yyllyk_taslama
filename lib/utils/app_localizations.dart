import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Lightweight, code-based localization for English, Russian, and Turkmen.
class AppLocalizations {
  AppLocalizations(this.locale) {
    Intl.defaultLocale = locale.languageCode;
  }

  final Locale locale;

  static const supportedLocales = [Locale('en'), Locale('ru'), Locale('tk')];

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static AppLocalizations fromLocale(Locale locale) => AppLocalizations(locale);

  static const _values = {
    'en': {
      'appTitle': 'Birthday Reminder',
      'addPersonTitle': 'Add Birthday',
      'editPersonTitle': 'Edit Details',
      'lightThemeTooltip': 'Light theme',
      'darkThemeTooltip': 'Dark theme',
      'peopleListTooltip': 'Saved people',
      'newPersonHeader': 'Add a new person',
      'newPersonSubtitle': 'Enter details so you never miss their birthday.',
      'pickFromContacts': 'Pick from contacts',
      'personDetails': 'Person details',
      'name': 'Name',
      'nameRequired': 'Name is required.',
      'phone': 'Phone number',
      'phoneRequired': 'Phone number is required.',
      'phoneFormatError': 'Use +993 and 8 digits (e.g. +993 61 23 45 67).',
      'birthday': 'Birthday',
      'birthdayRequired': 'Pick a birthday.',
      'pickBirthdayHint': 'Pick a birthday',
      'occasion': 'Occasion',
      'occasionBirthday': 'Birthday',
      'occasionAnniversary': 'Anniversary',
      'occasionWedding': 'Wedding',
      'occasionHoliday': 'Holiday',
      'relationship': 'Relationship',
      'actionsOnBirthday': 'Actions on birthday',
      'actionCall': 'Call this person',
      'actionMessage': 'Send a message',
      'reminders': 'Reminders',
      'remindDayBefore': '1 day before',
      'remindHourBefore': '1 hour before',
      'customMessageLabel': 'Custom SMS',
      'customMessageHelper':
          'Optional. Use {name} to insert the person\'s name. Leave empty to use the default template.',
      'customMessageHint': 'e.g. Happy birthday, {name}! See you tonight.',
      'savePerson': 'Save person',
      'saveChanges': 'Save changes',
      'contactsNotSupported': 'Contacts are only available on Android/iOS.',
      'contactsPermissionDenied': 'Contacts permission denied.',
      'contactNotFound': 'Contact not found.',
      'contactMissingData': 'Contact data missing.',
      'saveUpdatedWithReminders': 'Updated and reminders scheduled.',
      'saveCreatedWithReminders': 'Person saved and reminders scheduled.',
      'saveUpdatedReminderFail':
          'Updated, but reminders failed. Check debug logs.',
      'saveCreatedReminderFail':
          'Saved, but reminders failed. Check debug logs.',
      'peopleListTitle': 'Saved people',
      'peopleLoadError': 'Failed to load people. Please try again.',
      'noPeopleFound': 'No people match your search.',
      'tryAnotherKeyword': 'Try another keyword.',
      'delete': 'Delete',
      'deleteQuestion': 'Delete?',
      'cancel': 'Cancel',
      'statToday': 'Today',
      'statWeek': 'This week',
      'statMonth': 'This month',
      'statTotal': 'Total',
      'search': 'Search',
      'searchHint': 'Name or phone number',
      'clear': 'Clear',
      'sort': 'Sort',
      'sortByName': 'By name',
      'sortByCreated': 'By added date',
      'sortByUpcoming': 'By upcoming date',
      'edit': 'Edit',
      'call': 'Call',
      'sendMessage': 'Send message',
      'ageSuffix': 'yrs',
      'notificationChannelName': 'Reminders',
      'notificationChannelDescription': 'Reminders for upcoming occasions',
      'notificationTodayTitle': 'Reminder today',
      'notificationReminderTitle': 'Upcoming reminder',
      'whenTomorrow': 'tomorrow',
      'whenInHour': 'in 1 hour',
      'changeLanguage': 'Change language',
      'settingsTitle': 'Settings',
      'appearance': 'Appearance',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'themeSystem': 'System default',
      'language': 'Language',
      'languageEnglish': 'English',
      'languageRussian': 'Русский',
      'languageTurkmen': 'Türkmençe',
      'notificationTimes': 'Notification times',
      'timeSlot1': 'Morning reminder',
      'timeSlot2': 'Midday reminder',
      'timeSlot3': 'Evening reminder',
      'relationshipFriend': 'Friend',
      'relationshipFamily': 'Family',
      'relationshipColleague': 'Colleague',
      'relationshipOther': 'Other',
      'deleteConfirmTemplate': 'Delete info for {name}?',
    },
    'ru': {
      'appTitle': 'Напоминание',
      'addPersonTitle': 'Добавить событие',
      'editPersonTitle': 'Изменить данные',
      'lightThemeTooltip': 'Светлая тема',
      'darkThemeTooltip': 'Тёмная тема',
      'peopleListTooltip': 'Сохранённые люди',
      'newPersonHeader': 'Добавьте нового человека',
      'newPersonSubtitle':
          'Введите данные, чтобы не забыть поздравить вовремя.',
      'pickFromContacts': 'Выбрать из контактов',
      'personDetails': 'Данные человека',
      'name': 'Имя',
      'nameRequired': 'Имя обязательно.',
      'phone': 'Номер телефона',
      'phoneRequired': 'Номер телефона обязателен.',
      'phoneFormatError': 'Нужно +993 и 8 цифр (пример: +993 61 23 45 67).',
      'birthday': 'Дата',
      'birthdayRequired': 'Выберите дату.',
      'pickBirthdayHint': 'Выберите дату',
      'occasion': 'Событие',
      'occasionBirthday': 'День рождения',
      'occasionAnniversary': 'Годовщина',
      'occasionWedding': 'Свадьба',
      'occasionHoliday': 'Праздник',
      'relationship': 'Отношение',
      'actionsOnBirthday': 'Действия',
      'actionCall': 'Позвонить',
      'actionMessage': 'Отправить сообщение',
      'reminders': 'Напоминания',
      'remindDayBefore': 'За 1 день',
      'remindHourBefore': 'За 1 час',
      'customMessageLabel': 'Своя SMS',
      'customMessageHelper':
          'Необязательно. Используйте {name} для подстановки имени. Если пусто, берётся шаблон по умолчанию.',
      'customMessageHint':
          'например: С днём рождения, {name}! До встречи вечером.',
      'savePerson': 'Сохранить',
      'saveChanges': 'Сохранить изменения',
      'contactsNotSupported': 'Контакты доступны только на Android/iOS.',
      'contactsPermissionDenied': 'Доступ к контактам запрещён.',
      'contactNotFound': 'Контакт не найден.',
      'contactMissingData': 'Нет данных контакта.',
      'saveUpdatedWithReminders': 'Обновлено, напоминания запланированы.',
      'saveCreatedWithReminders': 'Сохранено, напоминания запланированы.',
      'saveUpdatedReminderFail':
          'Обновлено, но напоминания не созданы. Проверьте логи.',
      'saveCreatedReminderFail':
          'Сохранено, но напоминания не созданы. Проверьте логи.',
      'peopleListTitle': 'Сохранённые люди',
      'peopleLoadError': 'Не удалось загрузить список. Попробуйте снова.',
      'noPeopleFound': 'По запросу никого не нашли.',
      'tryAnotherKeyword': 'Попробуйте другой запрос.',
      'delete': 'Удалить',
      'deleteQuestion': 'Удалить?',
      'cancel': 'Отмена',
      'statToday': 'Сегодня',
      'statWeek': 'На неделе',
      'statMonth': 'В этом месяце',
      'statTotal': 'Всего',
      'search': 'Поиск',
      'searchHint': 'Имя или телефон',
      'clear': 'Очистить',
      'sort': 'Сортировать',
      'sortByName': 'По имени',
      'sortByCreated': 'По дате добавления',
      'sortByUpcoming': 'По ближайшей дате',
      'edit': 'Редактировать',
      'call': 'Позвонить',
      'sendMessage': 'Сообщение',
      'ageSuffix': 'лет',
      'notificationChannelName': 'Напоминания',
      'notificationChannelDescription':
          'Уведомления о предстоящих событиях',
      'notificationTodayTitle': 'Напоминание сегодня',
      'notificationReminderTitle': 'Предстоящее напоминание',
      'whenTomorrow': 'завтра',
      'whenInHour': 'через 1 час',
      'changeLanguage': 'Сменить язык',
      'settingsTitle': 'Настройки',
      'appearance': 'Внешний вид',
      'themeLight': 'Светлая',
      'themeDark': 'Тёмная',
      'themeSystem': 'Системная',
      'language': 'Язык',
      'languageEnglish': 'English',
      'languageRussian': 'Русский',
      'languageTurkmen': 'Türkmençe',
      'notificationTimes': 'Время напоминаний',
      'timeSlot1': 'Утреннее напоминание',
      'timeSlot2': 'Дневное напоминание',
      'timeSlot3': 'Вечернее напоминание',
      'relationshipFriend': 'Друг',
      'relationshipFamily': 'Семья',
      'relationshipColleague': 'Коллега',
      'relationshipOther': 'Другое',
      'deleteConfirmTemplate': 'Удалить данные {name}?',
    },
    'tk': {
      'appTitle': 'Doglan gün ýatlatmasy',
      'addPersonTitle': 'Maglumat goş',
      'editPersonTitle': 'Maglumatlary üýtget',
      'lightThemeTooltip': 'Açyk tema',
      'darkThemeTooltip': 'Garaňky tema',
      'peopleListTooltip': 'Adamlar sanawy',
      'newPersonHeader': 'Täze adam goş',
      'newPersonSubtitle':
          'Doglan günlerini unutmazlyk üçin maglumatlary giriziň.',
      'pickFromContacts': 'Kontaktdan saýla',
      'personDetails': 'Adam maglumatlary',
      'name': 'Ady',
      'nameRequired': 'Ady hökmany.',
      'phone': 'Telefon belgisi',
      'phoneRequired': 'Telefon belgisi hökmany.',
      'phoneFormatError': 'Belgi +993-den soň 8 sany san bolmaly.',
      'birthday': 'Sene',
      'birthdayRequired': 'Sene saýlaň.',
      'pickBirthdayHint': 'Sene saýla',
      'occasion': 'Çäre',
      'occasionBirthday': 'Doglan güni',
      'occasionAnniversary': 'Ýyl dönümi',
      'occasionWedding': 'Toý',
      'occasionHoliday': 'Baýram',
      'relationship': 'Gatnaşyk',
      'actionsOnBirthday': 'Çärä deň işler',
      'actionCall': 'Bu adama jaň et',
      'actionMessage': 'Habar iber',
      'reminders': 'Ýatlatmalar',
      'remindDayBefore': '1 gün öň',
      'remindHourBefore': '1 sagat öň',
      'customMessageLabel': 'Hususy SMS',
      'customMessageHelper':
          'Islege görä. {name} ýazsaňyz, ady awtomatik goýular. Boş goýsaňyz, deslapky şablon ulanylar.',
      'customMessageHint': 'mysal: Doglan günüň gutly bolsun, {name}!',
      'savePerson': 'Adamy ýazga al',
      'saveChanges': 'Üýtgetmeleri sakla',
      'contactsNotSupported': 'Kontaktlar diňe Android/iOS-da elýeterli.',
      'contactsPermissionDenied': 'Kontaktlara rugsat berilmedi.',
      'contactNotFound': 'Kontakt tapylmady.',
      'contactMissingData': 'Kontakt maglumatlary tapylmady.',
      'saveUpdatedWithReminders':
          'Maglumatlar täzelendi we ýatlatmalar goýuldy.',
      'saveCreatedWithReminders': 'Adam ýazga alyndy we ýatlatmalar goýuldy.',
      'saveUpdatedReminderFail':
          'Maglumatlar täzelendi, ýöne ýatlatmalar başartmady.',
      'saveCreatedReminderFail':
          'Ýazga aldyk, ýöne ýatlatmalar başartmady.',
      'peopleListTitle': 'Ýazga alnan adamlar',
      'peopleLoadError': 'Adamlar ýüklenmedi. Täzeden synanyşyň.',
      'noPeopleFound': 'Gözleg boýunça adam tapylmady.',
      'tryAnotherKeyword': 'Başga söz bilen synanyşyň.',
      'delete': 'Poz',
      'deleteQuestion': 'Pozmak?',
      'cancel': 'Goýbolsun',
      'statToday': 'Şu gün',
      'statWeek': 'Şu hepde',
      'statMonth': 'Şu aý',
      'statTotal': 'Jemi',
      'search': 'Gözle',
      'searchHint': 'Ady ýa-da telefon belgisi',
      'clear': 'Arassala',
      'sort': 'Tertiple',
      'sortByName': 'Ada görä',
      'sortByCreated': 'Goşulan senesine görä',
      'sortByUpcoming': 'Ýakyn sene boýunça',
      'edit': 'Üýtget',
      'call': 'Jaň et',
      'sendMessage': 'Habar iber',
      'ageSuffix': 'ýaş',
      'notificationChannelName': 'Ýatlatmalar',
      'notificationChannelDescription':
          'Geljegi çäreler üçin ýatlatmalar',
      'notificationTodayTitle': 'Şu gün ýatlatma',
      'notificationReminderTitle': 'Ýakyn ýatlatma',
      'whenTomorrow': 'ertir',
      'whenInHour': '1 sagatdan soň',
      'changeLanguage': 'Dili üýtget',
      'settingsTitle': 'Sazlamalar',
      'appearance': 'Görnüş',
      'themeLight': 'Açyk',
      'themeDark': 'Garaňky',
      'themeSystem': 'Ulgamlyk',
      'language': 'Dil',
      'languageEnglish': 'English',
      'languageRussian': 'Русский',
      'languageTurkmen': 'Türkmençe',
      'notificationTimes': 'Bildiriş wagty (3 sapar)',
      'timeSlot1': 'Irden ýatlatma',
      'timeSlot2': 'Öýlän ýatlatma',
      'timeSlot3': 'Agşam ýatlatma',
      'relationshipFriend': 'Dost',
      'relationshipFamily': 'Maşgala',
      'relationshipColleague': 'Işdeş',
      'relationshipOther': 'Başga',
      'deleteConfirmTemplate': '{name} maglumatlaryny pozmak isleýärsiňizmi?',
    },
  };

  String _string(String key) {
    return _values[locale.languageCode]?[key] ?? _values['en']![key] ?? key;
  }

  // Basic getters
  String get appTitle => _string('appTitle');
  String get addPersonTitle => _string('addPersonTitle');
  String get editPersonTitle => _string('editPersonTitle');
  String get lightThemeTooltip => _string('lightThemeTooltip');
  String get darkThemeTooltip => _string('darkThemeTooltip');
  String get peopleListTooltip => _string('peopleListTooltip');
  String get newPersonHeader => _string('newPersonHeader');
  String get newPersonSubtitle => _string('newPersonSubtitle');
  String get pickFromContacts => _string('pickFromContacts');
  String get personDetails => _string('personDetails');
  String get name => _string('name');
  String get nameRequired => _string('nameRequired');
  String get phone => _string('phone');
  String get phoneRequired => _string('phoneRequired');
  String get phoneFormatError => _string('phoneFormatError');
  String get birthday => _string('birthday');
  String get birthdayRequired => _string('birthdayRequired');
  String get pickBirthdayHint => _string('pickBirthdayHint');
  String get occasion => _string('occasion');
  String get occasionBirthday => _string('occasionBirthday');
  String get occasionAnniversary => _string('occasionAnniversary');
  String get occasionWedding => _string('occasionWedding');
  String get occasionHoliday => _string('occasionHoliday');
  String get relationship => _string('relationship');
  String get actionsOnBirthday => _string('actionsOnBirthday');
  String get actionCall => _string('actionCall');
  String get actionMessage => _string('actionMessage');
  String get reminders => _string('reminders');
  String get remindDayBefore => _string('remindDayBefore');
  String get remindHourBefore => _string('remindHourBefore');
  String get customMessageLabel => _string('customMessageLabel');
  String get customMessageHelper => _string('customMessageHelper');
  String get customMessageHint => _string('customMessageHint');
  String get savePerson => _string('savePerson');
  String get saveChanges => _string('saveChanges');
  String get contactsNotSupported => _string('contactsNotSupported');
  String get contactsPermissionDenied => _string('contactsPermissionDenied');
  String get contactNotFound => _string('contactNotFound');
  String get contactMissingData => _string('contactMissingData');
  String get saveUpdatedWithReminders => _string('saveUpdatedWithReminders');
  String get saveCreatedWithReminders => _string('saveCreatedWithReminders');
  String get saveUpdatedReminderFail => _string('saveUpdatedReminderFail');
  String get saveCreatedReminderFail => _string('saveCreatedReminderFail');
  String get peopleListTitle => _string('peopleListTitle');
  String get peopleLoadError => _string('peopleLoadError');
  String get noPeopleFound => _string('noPeopleFound');
  String get tryAnotherKeyword => _string('tryAnotherKeyword');
  String get delete => _string('delete');
  String get deleteQuestion => _string('deleteQuestion');
  String get cancel => _string('cancel');
  String get statToday => _string('statToday');
  String get statWeek => _string('statWeek');
  String get statMonth => _string('statMonth');
  String get statTotal => _string('statTotal');
  String get search => _string('search');
  String get searchHint => _string('searchHint');
  String get clear => _string('clear');
  String get sort => _string('sort');
  String get sortByName => _string('sortByName');
  String get sortByCreated => _string('sortByCreated');
  String get sortByUpcoming => _string('sortByUpcoming');
  String get edit => _string('edit');
  String get call => _string('call');
  String get sendMessage => _string('sendMessage');
  String get ageSuffix => _string('ageSuffix');
  String get notificationChannelName => _string('notificationChannelName');
  String get notificationChannelDescription =>
      _string('notificationChannelDescription');
  String get notificationTodayTitle => _string('notificationTodayTitle');
  String get notificationReminderTitle => _string('notificationReminderTitle');
  String get whenTomorrow => _string('whenTomorrow');
  String get whenInHour => _string('whenInHour');
  String get changeLanguage => _string('changeLanguage');
  String get settingsTitle => _string('settingsTitle');
  String get appearance => _string('appearance');
  String get themeLight => _string('themeLight');
  String get themeDark => _string('themeDark');
  String get themeSystem => _string('themeSystem');
  String get language => _string('language');
  String get languageEnglish => _string('languageEnglish');
  String get languageRussian => _string('languageRussian');
  String get languageTurkmen => _string('languageTurkmen');
  String get notificationTimes => _string('notificationTimes');
  String timeSlot(int index) {
    switch (index) {
      case 1:
        return _string('timeSlot1');
      case 2:
        return _string('timeSlot2');
      case 3:
        return _string('timeSlot3');
      default:
        return _string('timeSlot1');
    }
  }

  String get relationshipFriend => _string('relationshipFriend');
  String get relationshipFamily => _string('relationshipFamily');
  String get relationshipColleague => _string('relationshipColleague');
  String get relationshipOther => _string('relationshipOther');

  String deleteConfirm(String name) =>
      _replace(_string('deleteConfirmTemplate'), {'name': name});

  String relationshipLabel(String key) {
    switch (key) {
      case 'friend':
        return relationshipFriend;
      case 'family':
        return relationshipFamily;
      case 'colleague':
        return relationshipColleague;
      case 'other':
        return relationshipOther;
      default:
        return key;
    }
  }

  String occasionLabel(String key) {
    switch (key) {
      case 'anniversary':
        return occasionAnniversary;
      case 'wedding':
        return occasionWedding;
      case 'holiday':
        return occasionHoliday;
      case 'birthday':
      default:
        return occasionBirthday;
    }
  }

  String daysUntilLabel(int days) {
    if (days == 0) return statToday;
    if (days == 1) {
      switch (locale.languageCode) {
        case 'ru':
          return '1 день остался';
        case 'tk':
          return '1 gün galdy';
        default:
          return '1 day left';
      }
    }
    switch (locale.languageCode) {
      case 'ru':
        return '$days дней осталось';
      case 'tk':
        return '$days gün galdy';
      default:
        return '$days days left';
    }
  }

  String ageLabel(int age) {
    switch (locale.languageCode) {
      case 'ru':
        return '$age $ageSuffix';
      case 'tk':
        return '$age $ageSuffix';
      default:
        return '$age $ageSuffix';
    }
  }

  String birthdayNotificationBody(String relationship, String name) {
    switch (locale.languageCode) {
      case 'ru':
        return 'Привет! Сегодня день рождения вашего $relationship $name. Не забудьте поздравить!';
      case 'tk':
        return 'Salam! Şu gün siziň $relationship $name-nyň doglan güni. Gutlaň!';
      default:
        return "Hi! Today is your $relationship $name's birthday. Congratulate them!";
    }
  }

  String occasionNotificationBody(String occasionLabelText, String name) {
    switch (locale.languageCode) {
      case 'ru':
        return 'Сегодня $occasionLabelText у $name. Поздравьте!';
      case 'tk':
        return 'Şu gün $name üçin $occasionLabelText. Gutlaň!';
      default:
        return 'Today is $name\'s $occasionLabelText. Celebrate!';
    }
  }

  String reminderBody(String name, String whenLabel, String occasionLabelText) {
    switch (locale.languageCode) {
      case 'ru':
        return 'Напоминание: $occasionLabelText $name — $whenLabel.';
      case 'tk':
        return 'Ýatlatma: $name üçin $occasionLabelText $whenLabel.';
      default:
        return 'Reminder: $name\'s $occasionLabelText is $whenLabel.';
    }
  }

  String birthdaySms(String relationshipKey, String name) {
    switch (relationshipKey) {
      case 'family':
        return _familySms(name);
      case 'colleague':
        return _colleagueSms(name);
      case 'friend':
        return _friendSms(name);
      case 'other':
      default:
        return _otherSms(name);
    }
  }

  String occasionSms(String occasionKey, String relationshipKey, String name) {
    if (occasionKey == 'birthday') {
      return birthdaySms(relationshipKey, name);
    }
    switch (locale.languageCode) {
      case 'ru':
        return 'Поздравляю с $occasionKey, $name! Всего наилучшего!';
      case 'tk':
        return '$occasionKey gutly bolsun, $name! Iň gowy arzuwlar bilen.';
      default:
        return 'Happy $occasionKey, $name! Best wishes.';
    }
  }

  String _friendSms(String name) {
    switch (locale.languageCode) {
      case 'ru':
        return 'С днём рождения, $name! Пусть день будет полон радости и смеха.';
      case 'tk':
        return 'Doglan günüň gutly bolsun, $name! Günüň şatlyk we gülki bilen doly bolsun.';
      default:
        return "Happy birthday, $name! Wishing you a day full of joy and laughter.";
    }
  }

  String _familySms(String name) {
    switch (locale.languageCode) {
      case 'ru':
        return 'С днём рождения, $name! Спасибо, что ты в нашей семье. Здоровья и любви!';
      case 'tk':
        return 'Doglan günüň gutly bolsun, $name! Maşgalaňda bolanyň üçin minnetdar. Söýgi we saglyk arzuw edýärin.';
      default:
        return "Happy birthday, $name! Grateful to have you in the family. Wishing you love, health, and a wonderful year.";
    }
  }

  String _colleagueSms(String name) {
    switch (locale.languageCode) {
      case 'ru':
        return 'С днём рождения, $name! Отличного дня и успешного года.';
      case 'tk':
        return 'Doglan günüň gutly bolsun, $name! Size gowy gün we üstünlik arzuw edýärin.';
      default:
        return "Happy birthday, $name! Have a great day and an amazing year.";
    }
  }

  String _otherSms(String name) {
    switch (locale.languageCode) {
      case 'ru':
        return 'С днём рождения, $name! Желаю радости и прекрасного года.';
      case 'tk':
        return 'Doglan günüň gutly bolsun, $name! Şatlyk we ajaýyp ýyl arzuw edýärin.';
      default:
        return "Happy birthday, $name! Wishing you a joyful day and a fantastic year.";
    }
  }

  String _replace(String template, Map<String, String> values) {
    var result = template;
    values.forEach((key, value) {
      result = result.replaceAll('{$key}', value);
    });
    return result;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
        (l) => l.languageCode == locale.languageCode,
      );

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

const appLocalizationsDelegate = _AppLocalizationsDelegate();
