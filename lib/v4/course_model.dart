/// A word: text, meaning, pronunciation.
class W {
  final String text, meaning, say;
  const W(this.text, this.meaning, this.say);
}

/// A pair: phrase and its meaning (also used for dialogue lines and quiz items).
class E {
  final String a, b;
  const E(this.a, this.b);
}

class Lesson {
  final String title, goal;
  final int mins;
  final List<W> vocab;
  final List<E> phrases, dialogue;
  final String culture, grammar;
  final List<E> check;
  const Lesson(this.title, this.goal, this.mins, this.vocab, this.phrases, this.dialogue, this.culture, this.grammar, this.check);
}

class Course {
  final String code, name, native, region, title, about;
  final List<List<Lesson>> units;
  const Course(this.code, this.name, this.native, this.region, this.title, this.about, this.units);
  List<Lesson> get lessons => [for (final u in units) ...u];
}

/// Every language Nuru knows about (from the backend catalog). `ready` = an approved course exists.
class Lang {
  final String code, name, native, region, flag;
  final bool ready;
  const Lang(this.code, this.name, this.native, this.region, this.flag, {this.ready = false});
}

const languages = [
  Lang('swa', 'Swahili', 'Kiswahili', 'East Africa', '🇹🇿', ready: true),
  Lang('yor', 'Yorùbá', 'Èdè Yorùbá', 'West Africa', '🇳🇬', ready: true),
  Lang('hau', 'Hausa', 'Harshen Hausa', 'West Africa', '🇳🇬', ready: true),
  Lang('zul', 'isiZulu', 'isiZulu', 'Southern Africa', '🇿🇦', ready: true),
  Lang('afr', 'Afrikaans', 'Afrikaans', 'Southern Africa', '🇿🇦', ready: true),
  Lang('eng', 'English', 'English', 'Across Africa', '🌍', ready: true),
  Lang('fra', 'French', 'Français', 'Across Africa', '🌍', ready: true),
  Lang('ibo', 'Igbo', 'Asụsụ Igbo', 'West Africa', '🇳🇬'),
  Lang('amh', 'Amharic', 'አማርኛ', 'East Africa', '🇪🇹'),
  Lang('xho', 'isiXhosa', 'isiXhosa', 'Southern Africa', '🇿🇦'),
  Lang('twi', 'Twi', 'Twi', 'West Africa', '🇬🇭'),
  Lang('wol', 'Wolof', 'Wolof', 'West Africa', '🇸🇳'),
  Lang('som', 'Somali', 'Soomaali', 'East Africa', '🇸🇴'),
  Lang('lug', 'Luganda', 'Oluganda', 'East Africa', '🇺🇬'),
  Lang('kin', 'Kinyarwanda', 'Ikinyarwanda', 'East Africa', '🇷🇼'),
  Lang('sna', 'Shona', 'chiShona', 'Southern Africa', '🇿🇼'),
  Lang('nya', 'Chichewa', 'Chichewa', 'Southern Africa', '🇲🇼'),
  Lang('lin', 'Lingala', 'Lingála', 'Central Africa', '🇨🇩'),
  Lang('orm', 'Oromo', 'Afaan Oromoo', 'East Africa', '🇪🇹'),
  Lang('ful', 'Fula', 'Pulaar', 'West Africa', '🇸🇳'),
  Lang('sot', 'Sesotho', 'Sesotho', 'Southern Africa', '🇱🇸'),
  Lang('tsn', 'Setswana', 'Setswana', 'Southern Africa', '🇧🇼'),
  Lang('kam', 'Kamba', 'Kikamba', 'East Africa', '🇰🇪'),
  Lang('mlg', 'Malagasy', 'Malagasy', 'Indian Ocean', '🇲🇬'),
];

Lang langOf(String code) => languages.firstWhere((l) => l.code == code, orElse: () => languages.first);

/// The greeting each language opens with, for warm little touches.
const hello = {
  'swa': 'Habari', 'yor': 'Ẹ káàbọ̀', 'hau': 'Sannu', 'zul': 'Sawubona', 'afr': 'Hallo', 'eng': 'Hello', 'fra': 'Bonjour',
  'ibo': 'Nnọọ', 'amh': 'Selam', 'twi': 'Akwaaba', 'wol': 'Nanga def', 'xho': 'Molo',
};

/// A photo for each lesson slot (12 per A0 course), chosen to match the lesson topic.
const lessonPhotos = [
  'attire2.jpg', 'pointing.jpg', 'attire1.jpg', //
  'boutique.jpg', 'walking.jpg', 'tailors.jpg', //
  'family.jpg', 'selfie4.jpg', 'w_selfie.jpg', //
  'rice.jpg', 'streetfood.jpg', 'zanzi_sunset.jpg',
];
