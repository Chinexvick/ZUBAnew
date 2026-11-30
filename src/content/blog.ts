import type { PhotoSource } from '../components/Photo';

/**
 * Blog content. Kept as structured data (not HTML) so it can be swapped for a CMS / backend
 * later: the API only needs to return posts in this same shape.
 */
export type Block =
  | { type: 'p'; text: string }
  | { type: 'h2'; text: string }
  | { type: 'h3'; text: string }
  | { type: 'ul'; items: string[] }
  | { type: 'ol'; items: string[] }
  | { type: 'quote'; text: string }
  | { type: 'callout'; title: string; text: string };

export type Post = {
  slug: string;
  title: string;
  excerpt: string;
  category: 'West Africa' | 'East Africa' | 'Southern Africa';
  date: string; // ISO date
  author: string;
  image: PhotoSource;
  body: Block[];
};

/** Long reads on places, history, people, food and language. Photos from Pexels. */
export const posts: Post[] = [
  {
    "slug": "lagos-eko-the-city-that-never-sits-down",
    "title": "Lagos: the city that never sits down",
    "excerpt": "Fishing village, colonial port, former capital, and now the loudest, busiest, most stylish city in West Africa. A walk through Lagos: its history, its people, its parties, its food and the Yoruba you will hear on every corner.",
    "category": "West Africa",
    "date": "2026-11-28",
    "author": "Zualingo Team",
    "image": {
      "pexels": 37405043,
      "alt": "Lagos lagoon with the city skyline and a speedboat"
    },
    "body": [
      {
        "type": "p",
        "text": "Arrive in Lagos at six in the morning and the city is already in a hurry. Yellow danfo buses lean into the bends of Third Mainland Bridge, conductors hang out of the doors calling their routes, “Obalende! CMS! Oshodi!”, and a woman balancing a tray of bread on her head somehow moves faster through the traffic than the cars. Nobody in Lagos is waiting for the day to start. They started it an hour ago."
      },
      {
        "type": "p",
        "text": "It is a city that is easy to describe in numbers, with tens of millions of people depending on where you draw the line, but numbers miss the point. Lagos is a mood. It is ambition and noise and humour, all at the same time, and once you have been there you understand why so many Nigerians say there is no place quite like it."
      },
      {
        "type": "h2",
        "text": "From Eko to Lagos"
      },
      {
        "type": "p",
        "text": "Long before it was a megacity, this stretch of lagoons, creeks and islands was home to Awori Yoruba fishing and farming communities. They called the island settlement Eko, and many Lagosians still do. You will hear it in the city’s favourite slogan, “Eko o ni baje”, which loosely means “Lagos will not be spoiled”, said with pride and a bit of defiance."
      },
      {
        "type": "p",
        "text": "Portuguese traders arrived in the 1400s and named the place Lagos, after the lakes and lagoons around it. Over the centuries it grew into an important port under the Oba of Lagos, and it was pulled into the Atlantic trade, including the trade in enslaved people. In 1861 Britain annexed Lagos as a colony, and it later became the capital of colonial Nigeria. After independence in 1960 it stayed the capital until 1991, when the government moved to Abuja."
      },
      {
        "type": "p",
        "text": "Losing the title did not slow Lagos down at all. It stayed the country’s business centre, the home of its banks, its ports, its film industry and most of its music. The Oba of Lagos is still there too, a traditional ruler with a palace on Lagos Island, a reminder that the old city of Eko sits underneath all the glass towers."
      },
      {
        "type": "h2",
        "text": "What Lagosians are known for"
      },
      {
        "type": "p",
        "text": "If you ask Nigerians from other states, they will tell you Lagosians are sharp, fast-talking and always working on three things at once. There is truth in it. The city runs on hustle: a banker who sells shoes on Instagram, a driver who is also a music producer, a student who runs a small catering business from her mother’s kitchen. Everyone has a side plan."
      },
      {
        "type": "p",
        "text": "Lagos is also the engine of Nigerian culture. Nollywood films are shot across the city. Afrobeats, now played in clubs from London to Nairobi, grew out of studios in Surulere, Lekki and Ikeja, and before that Fela Kuti created Afrobeat at his Shrine in Ikeja. Today the New Afrika Shrine still fills up on weekend nights. In Yaba, young developers have built so many startups that people jokingly call the area “Yabacon Valley”."
      },
      {
        "type": "p",
        "text": "And then there is style. Lagos is one of the best-dressed cities in the world, and it takes clothes seriously. On a single street you can see agbada with wide embroidered sleeves, ankara prints cut into modern shapes, and designer streetwear, often on the same group of friends."
      },
      {
        "type": "h2",
        "text": "How people live"
      },
      {
        "type": "p",
        "text": "Weekdays in Lagos are about getting there. Traffic, which everyone calls “go-slow”, decides when people leave home, when they eat and how they plan meetings. Many workers on the mainland leave before dawn to beat the jams to Victoria Island. Street sellers work the traffic like a moving market, selling plantain chips, phone chargers, cold water in sachets and newspapers through car windows."
      },
      {
        "type": "p",
        "text": "Weekends are for celebrating. The Lagos “owambe” is a party with no small version. Weddings, birthdays, naming ceremonies, house warmings and even funerals become huge events with live bands, hundreds of guests and a dress code called aso ebi: family and friends buy the same fabric and have it tailored, so the whole crowd matches. Women tie gele, tall head wraps folded into dramatic shapes. When the music peaks, guests “spray” money, pressing crisp notes onto the foreheads of dancers as a blessing."
      },
      {
        "type": "quote",
        "text": "“Ile la ti n ko eso r’ode.” Good character starts at home before it goes outside. (Yoruba proverb)"
      },
      {
        "type": "p",
        "text": "Respect is built into daily life. Younger people greet elders properly, and you will still see a young man prostrate, called dobale, or a young woman kneel, called ikunle, when greeting a parent or an elder in traditional homes. Lagos is modern, but it has not dropped its manners."
      },
      {
        "type": "h2",
        "text": "The food"
      },
      {
        "type": "p",
        "text": "Start with jollof rice, the dish Nigerians will defend in any argument with Ghanaians. Rice is cooked in a rich tomato, pepper and onion base until it soaks up every bit of flavour. The best version is “party jollof”, cooked over firewood in huge pots at owambes, where the rice at the bottom catches slightly and gives the whole pot a smoky taste. Serve it with fried plantain, called dodo, and chicken or beef."
      },
      {
        "type": "p",
        "text": "Then find a buka, also called a mama put: a simple local restaurant where you point at what you want. Order amala, a soft dark swallow made from yam flour, with ewedu (jute leaf soup) and gbegiri (bean soup). When all three come together with a stew it is called abula, and it is one of the great Yoruba meals. Other swallows include eba from cassava and pounded yam, eaten with egusi, efo riro or okra soups."
      },
      {
        "type": "ul",
        "items": [
          "Suya: thin slices of spiced beef grilled on sticks and dusted with yaji, a peanut and pepper mix. It came from the north but every Lagos street corner has a suya spot at night.",
          "Boli and fish: roasted plantain with grilled fish and pepper sauce, a favourite street food.",
          "Puff-puff: sweet fried dough balls served at every party.",
          "Agege bread: soft, slightly sweet, sold everywhere in the morning, perfect with akara (bean fritters).",
          "Pepper soup: light, spicy broth with goat meat or catfish, often eaten in the evening with a cold drink."
        ]
      },
      {
        "type": "h2",
        "text": "The language"
      },
      {
        "type": "p",
        "text": "Lagos is Yoruba land, and Yoruba is everywhere: in the markets, in music lyrics, in the way people greet you. But Lagos is also home to people from every part of Nigeria, so Nigerian Pidgin and English mix freely with Yoruba. One sentence can switch languages two or three times."
      },
      {
        "type": "p",
        "text": "Yoruba is tonal. The same letters can mean different things depending on whether your voice goes up, down or stays level, which is why the accent marks matter. Greetings also change with the time of day and with respect: “E” is used for elders and people you do not know well."
      },
      {
        "type": "ul",
        "items": [
          "E kaaro / Kaaro: Good morning (to an elder / to a friend).",
          "E kaasan: Good afternoon. E kale: Good evening.",
          "Bawo ni?: How are you? Reply: Daadaa ni (I’m fine).",
          "E se / O se: Thank you (to an elder / to a friend).",
          "Elo ni?: How much is it?",
          "In Pidgin: “How far?” (Hi, how are things?) and “No wahala” (No problem)."
        ]
      },
      {
        "type": "h2",
        "text": "Places to see"
      },
      {
        "type": "ul",
        "items": [
          "Lekki Conservation Centre: forest, monkeys and a long canopy walkway above the trees.",
          "Nike Art Gallery in Lekki: several floors of Nigerian paintings, beadwork, textiles and sculpture.",
          "Freedom Park on Lagos Island: a former colonial prison turned into a park and arts space.",
          "Balogun Market: fabric, shoes, everything. Go early and bring patience.",
          "Kalakuta Museum in Ikeja: Fela Kuti’s former home, now a museum about his life and music.",
          "The beaches: Tarkwa Bay by boat, or Elegushi and Oniru for a busy weekend crowd."
        ]
      },
      {
        "type": "callout",
        "title": "Before you go",
        "text": "Learn three greetings and one thank you. Lagosians respond warmly to anyone who tries a little Yoruba, and a well-placed “E se” can turn a seller into a friend. In Zualingo you can learn these phrases in the Yoruba course, read about the places above and ask people who live in Lagos for tips before you land."
      }
    ]
  },
  {
    "slug": "kano-a-thousand-years-of-trade-dye-and-horsemen",
    "title": "Kano: a thousand years of trade, dye and horsemen",
    "excerpt": "Old city walls, indigo dye pits still in use after centuries, horsemen in quilted armour at the Durbar, and one of the most widely spoken languages in Africa. Welcome to Kano, the heart of Hausa land.",
    "category": "West Africa",
    "date": "2026-11-24",
    "author": "Zualingo Team",
    "image": {
      "pexels": 33416531,
      "alt": "Men in traditional Hausa clothing at a celebration in Kano"
    },
    "body": [
      {
        "type": "p",
        "text": "In the old city of Kano the morning starts with the call to prayer drifting over mud-brick rooftops, then the clink of tea glasses, then the market. Donkeys and motorbikes squeeze through the same narrow lanes. A tailor works a pedal sewing machine under a tree, finishing the embroidery on a kaftan. A man walks past with a stack of colourful mats balanced on his head. It feels busy and calm at the same time, which is very Kano."
      },
      {
        "type": "p",
        "text": "Kano is the largest city in northern Nigeria and one of the oldest cities in West Africa. For centuries it was a meeting point at the end of the trans-Saharan trade routes, where goods, scholars and ideas from North Africa met the farms and workshops of the Sahel. Much of that history is still visible if you know where to look."
      },
      {
        "type": "h2",
        "text": "A city with walls and a long memory"
      },
      {
        "type": "p",
        "text": "According to local tradition, Kano began around Dala Hill, a rocky hill that still overlooks the old city. Over time it grew into one of the Hausa city-states, each with its own ruler and specialities. Kano became known for trade and crafts, and it built thick earthen walls with gates, or kofa, that controlled who came in and out. Parts of the walls and many of the gate names survive today: Kofar Mata, Kofar Nassarawa, Kofar Kabuga."
      },
      {
        "type": "p",
        "text": "Islam reached Kano through traders and scholars centuries ago, and the city became a centre of Islamic learning. The Emir’s palace, the Gidan Rumfa, dates back to the 15th century and is still the seat of the Emir of Kano today. In the early 1800s Kano became part of the Sokoto Caliphate, and in 1903 British forces took the city and folded it into colonial Nigeria. Through all of it, the emirate and its traditions carried on."
      },
      {
        "type": "h2",
        "text": "What Kano is known for"
      },
      {
        "type": "p",
        "text": "Ask anyone about Kano and they will mention the dye pits of Kofar Mata. Here, deep pits in the ground are filled with indigo dye, and dyers dip cloth again and again until it turns the deep blue that West Africa has prized for centuries. The pits have been in use for hundreds of years and the craft is still passed down through families. Watching the dyers work, then seeing the cloth beaten until it shines, is one of the most memorable things you can do in the city."
      },
      {
        "type": "p",
        "text": "Kano is also famous for the Durbar. During the Sallah celebrations at the end of Ramadan and at Eid al-Adha, horsemen from the emirate ride through the city in a grand procession. Riders wear brightly coloured robes and turbans, horses are dressed in decorated cloth and the riders charge forward towards the Emir in a show of loyalty, with drummers and trumpeters playing alongside. It is one of the great festivals of West Africa."
      },
      {
        "type": "p",
        "text": "The city has always been a place of crafts: leatherwork, weaving, embroidery and metalwork. Many of the soft goatskin leathers sold in North Africa and Europe in past centuries came from this region. Today Kano also has its own film industry, called Kannywood, which makes Hausa-language films watched across the north and in neighbouring countries."
      },
      {
        "type": "h2",
        "text": "How people live"
      },
      {
        "type": "p",
        "text": "Life in Kano moves around family, faith and hospitality. Greetings take time. People ask about your night, your family, your work and your tiredness before getting to the point, and rushing a greeting is considered rude. Men often wear the babban riga, a wide flowing robe, or a kaftan with a hula cap. Women wear colourful wrappers and headscarves, and henna designs called lalle decorate hands and feet for weddings and celebrations."
      },
      {
        "type": "p",
        "text": "Evenings are social. Friends gather on mats outside houses, drinking strong sweet tea and talking until late. Suya sellers light their grills as the sun goes down. Weddings are big community events with music, food and many days of celebration."
      },
      {
        "type": "quote",
        "text": "“Sannu sannu, bai hana zuwa.” Going slowly does not stop you from arriving. (Hausa proverb)"
      },
      {
        "type": "h2",
        "text": "The food"
      },
      {
        "type": "p",
        "text": "Northern Nigerian food is filling, smoky and built around grains like rice, millet and sorghum. The staple is tuwo, a smooth swallow often made from rice (tuwo shinkafa) or millet, eaten with soup."
      },
      {
        "type": "ul",
        "items": [
          "Tuwo shinkafa with miyan kuka: soft rice tuwo with a dark, earthy soup made from dried baobab leaves.",
          "Miyan taushe: a soup made with pumpkin, spinach and groundnuts, rich and slightly sweet.",
          "Masa: small fermented rice cakes cooked in special pans, eaten with spicy yaji or soup. A popular breakfast.",
          "Fura da nono: spiced millet balls crushed into fresh fermented milk. Cooling and filling on a hot day.",
          "Kilishi: thin sheets of dried beef coated in a peanut and pepper paste, the north’s favourite travel snack.",
          "Suya: this is where it comes from. Kano suya is spicy, smoky and served with sliced onions and tomatoes.",
          "Kunun gyada and kunun zaki: smooth drinks made from groundnuts or millet, often served at breakfast."
        ]
      },
      {
        "type": "h2",
        "text": "The language"
      },
      {
        "type": "p",
        "text": "Hausa is one of the most widely spoken languages in Africa. It is a first language for tens of millions of people in northern Nigeria and Niger, and a common trade language across West Africa, from Ghana to Cameroon and Chad. If you speak some Hausa, you can buy, sell and make friends across a huge part of the continent."
      },
      {
        "type": "p",
        "text": "Today Hausa is written in the Latin alphabet, but for centuries scholars also wrote it in Ajami, an Arabic-based script, and you will still see Ajami in some books and signs. Hausa greetings are rich and often come in pairs of question and answer."
      },
      {
        "type": "ul",
        "items": [
          "Sannu: Hello. Reply: Sannu kadai.",
          "Ina kwana?: Good morning (literally, how did you sleep?). Reply: Lafiya lau (Very well).",
          "Ina wuni?: Good afternoon (how is the day?).",
          "Ina gajiya?: How is the tiredness? Reply: Ba gajiya (No tiredness).",
          "Na gode: Thank you.",
          "Nawa ne?: How much is it?",
          "Sai anjima: See you later."
        ]
      },
      {
        "type": "h2",
        "text": "Places to see"
      },
      {
        "type": "ul",
        "items": [
          "Kofar Mata dye pits: centuries-old indigo dyeing, still active.",
          "Kurmi Market: one of the oldest markets in West Africa, full of fabrics, leather, spices and crafts.",
          "Gidan Makama Museum: a historic palace building that now holds exhibits on Kano’s history.",
          "The Emir’s palace (Gidan Rumfa): see it from outside, and during the Durbar the whole area comes alive.",
          "Dala Hill: climb it for a view over the old city and the place where Kano’s story begins."
        ]
      },
      {
        "type": "callout",
        "title": "Before you go",
        "text": "Dress modestly, greet slowly, and use your right hand to give and receive. Learn “Sannu” and “Na gode” and you will be welcomed everywhere. Zualingo’s Hausa lessons start with these greetings, and you can ask people in Kano about the Durbar dates before you plan your trip."
      }
    ]
  },
  {
    "slug": "enugu-and-igboland-yam-enterprise-and-proverbs",
    "title": "Igboland: yam, enterprise and the art of a good proverb",
    "excerpt": "From the coal hills of Enugu to the market of Onitsha and the ancient bronzes of Igbo-Ukwu, a journey into Igbo history, business sense, festivals, food and a language that loves a proverb.",
    "category": "West Africa",
    "date": "2026-11-20",
    "author": "Zualingo Team",
    "image": {
      "pexels": 31853996,
      "alt": "Aerial view of a busy market street in Enugu with yellow buses"
    },
    "body": [
      {
        "type": "p",
        "text": "In an Igbo home, a visitor is offered kola nut before anything else. The oldest man present holds it up, says a prayer, breaks it into pieces and shares it. Then someone says the words you will hear again and again in Igboland: “Onye wetara oji, wetara ndu.” Whoever brings kola brings life. It is a small ceremony, but it tells you a lot about the people: welcome comes first, words matter, and everything is shared."
      },
      {
        "type": "p",
        "text": "The Igbo people live mainly in south-eastern Nigeria, in states like Enugu, Anambra, Imo, Abia and Ebonyi, and there are large Igbo communities in every Nigerian city and across the world. This piece starts in Enugu and moves out across the region."
      },
      {
        "type": "h2",
        "text": "Bronzes, kings without crowns, and a coal city"
      },
      {
        "type": "p",
        "text": "Igbo history goes back a very long way. At Igbo-Ukwu in Anambra State, archaeologists found bronze objects made more than a thousand years ago: bowls, ornaments and ceremonial pieces cast with such fine detail that they surprised the world. They show a society with skilled craftsmen and long-distance trade, centuries before Europeans arrived on the coast."
      },
      {
        "type": "p",
        "text": "The town of Nri was the centre of an influential religious and cultural kingdom, led by the Eze Nri, whose priests travelled across Igboland to settle disputes and perform rituals. But much of Igboland was famously organised without kings at all. Villages were run by councils of elders, title holders, age grades and assemblies where people could speak. Many historians describe it as one of Africa’s most democratic traditional systems."
      },
      {
        "type": "p",
        "text": "Enugu itself is a newer city. Coal was found in the Udi hills in the early 1900s, and a mining town grew around it, which is why Enugu is still called the Coal City. It became the capital of Nigeria’s Eastern Region, and during the civil war of 1967 to 1970 it served as the first capital of the short-lived Republic of Biafra. Today it is a green, relaxed city of hills, government offices, universities and good restaurants."
      },
      {
        "type": "h2",
        "text": "What the Igbo are known for"
      },
      {
        "type": "p",
        "text": "Igbo people are known across Nigeria for business. Many of the country’s biggest markets, including the famous main market at Onitsha, are full of Igbo traders, and Igbo shop owners run businesses in every corner of Nigeria and beyond. Part of this comes from a tradition often called “igba boi” or “imu ahia”: a young person serves an established trader for several years, learning the business, and at the end the master helps them set up their own shop. It is an apprenticeship system that has built thousands of businesses."
      },
      {
        "type": "p",
        "text": "They are also known for literature and ideas. Chinua Achebe, whose novel Things Fall Apart is one of the most read African books in the world, was Igbo, and so is Chimamanda Ngozi Adichie. Achebe famously described proverbs as the palm oil that helps words go down, and Igbo conversation really is full of them. A good speaker does not just make a point. They wrap it in a proverb."
      },
      {
        "type": "quote",
        "text": "“Egbe bere, ugo bere.” Let the kite perch, and let the eagle perch too. Live and let live. (Igbo proverb)"
      },
      {
        "type": "h2",
        "text": "Festivals and lifestyle"
      },
      {
        "type": "p",
        "text": "The biggest celebration of the year in many Igbo communities is the New Yam Festival, called Iri Ji or Iwa Ji. Yam is the king of crops in Igboland, a symbol of hard work and wealth. Before the festival nobody eats the new harvest. Then, in a ceremony led by the traditional ruler or the eldest man, the first yams are offered and eaten, and the whole community celebrates with food, music, dancing and masquerades."
      },
      {
        "type": "p",
        "text": "Masquerades, called mmanwu, are a central part of Igbo culture. Masked figures in elaborate costumes appear at festivals and funerals, representing ancestors and spirits. Some are graceful dancers, others are fierce and chase the crowd, and children run screaming and laughing at the same time."
      },
      {
        "type": "p",
        "text": "At weddings and festivals, men wear the isiagu, a shirt printed with lion heads, often with a red cap that shows a man holds a chieftaincy title. Women wear blouses and double wrappers with head ties. And the soundtrack is often Igbo highlife, the guitar-led dance music made famous by artists like Chief Stephen Osita Osadebe."
      },
      {
        "type": "h2",
        "text": "The food"
      },
      {
        "type": "p",
        "text": "Igbo cooking is famous for its soups, and every family has its own version."
      },
      {
        "type": "ul",
        "items": [
          "Ofe onugbu: bitterleaf soup, thickened with cocoyam, with meat and stockfish. The leaves are washed until just a gentle bitterness remains.",
          "Ofe nsala: “white soup”, made without palm oil, often with fresh catfish and plenty of pepper. Traditionally given to new mothers.",
          "Oha soup: made with tender oha leaves, loved across the east.",
          "Abacha: African salad made from shredded cassava, palm oil, ugba (sliced oil bean) and garden egg leaves.",
          "Okpa: a steamed pudding made from Bambara nut flour, a breakfast favourite especially around Enugu and Nsukka.",
          "Nkwobi and isi ewu: spicy cow foot or goat head in a thick palm oil sauce, served in bars with cold drinks.",
          "Palm wine: fresh from the tree, sweet in the morning and stronger by evening."
        ]
      },
      {
        "type": "h2",
        "text": "The language"
      },
      {
        "type": "p",
        "text": "Igbo is a tonal language spoken by tens of millions of people. There are many dialects, and people from neighbouring towns sometimes joke about how differently they speak, but a standard form is used in books, radio and schools. Igbo names are full of meaning. Chukwuemeka means God has done great things. Ngozi means blessing. Nkechi means God’s own."
      },
      {
        "type": "ul",
        "items": [
          "Ndewo: Hello.",
          "Kedu?: How are you? Reply: O di mma (It is fine).",
          "Nno: Welcome.",
          "Daalu: Thank you.",
          "Biko: Please.",
          "Ego ole?: How much is it?",
          "Ka emesia: See you later."
        ]
      },
      {
        "type": "h2",
        "text": "Places to see"
      },
      {
        "type": "ul",
        "items": [
          "Ngwo Pine Forest near Enugu: tall pines, a small waterfall and a cave.",
          "Awhum Waterfall: a waterfall and a monastery in a peaceful valley outside Enugu.",
          "Milliken Hill: winding roads and views over the city.",
          "Ogbunike Caves in Anambra: a sacred cave system with its own yearly festival.",
          "Onitsha Main Market: one of the largest markets in West Africa, beside the River Niger.",
          "Igbo-Ukwu: the town where the ancient bronzes were found."
        ]
      },
      {
        "type": "callout",
        "title": "Before you go",
        "text": "Accept kola nut when it is offered, greet elders first, and try at least one soup you have never heard of. Zualingo’s Igbo course starts with greetings and the words you need at the market, and you can ask locals in Enugu which spots serve the best okpa."
      }
    ]
  },
  {
    "slug": "zanzibar-spice-sea-and-a-language-that-sailed",
    "title": "Zanzibar: spice, sea and a language that sailed",
    "excerpt": "Carved doors, clove farms, dhows on the horizon and a night food market under the stars. How a small island off Tanzania became a crossroads of Africa, Arabia and India, and gave the world much of its Swahili.",
    "category": "East Africa",
    "date": "2026-11-16",
    "author": "Zualingo Team",
    "image": {
      "pexels": 19752531,
      "alt": "A woman walking down a sunlit street in Stone Town, Zanzibar"
    },
    "body": [
      {
        "type": "p",
        "text": "Walk into Stone Town in the late afternoon and the first thing you notice are the doors. Huge wooden doors, carved with lotus flowers, chains and verses, some studded with brass spikes. Behind them are homes that have stood for well over a century, cool and quiet inside while the narrow lanes outside fill with bicycles, children coming home from school and the smell of cardamom and frying oil. Somewhere a radio plays taarab music. Somewhere else, two old men slap down pieces on a bao board and argue about the move."
      },
      {
        "type": "p",
        "text": "Zanzibar is an archipelago off the coast of Tanzania. Its main island, Unguja, is what most people mean when they say Zanzibar, and its old quarter, Stone Town, is one of the most atmospheric places in Africa. It is small, but its history touches three continents."
      },
      {
        "type": "h2",
        "text": "A crossroads on the monsoon winds"
      },
      {
        "type": "p",
        "text": "For centuries, seasonal monsoon winds carried sailing ships between East Africa, Arabia, Persia and India. Traders could sail south one season and home the next, and Zanzibar sat right in the middle of that route. Over time, African coastal communities, traders and settlers from across the Indian Ocean mixed, married and built a shared culture we now call Swahili, after the Arabic word for coasts."
      },
      {
        "type": "p",
        "text": "In the 1800s Zanzibar became the seat of the Omani sultans, who moved their capital here from Muscat. The island grew rich from cloves, which still grow on plantations across Unguja and neighbouring Pemba, and from trade in ivory. It also grew rich from the slave trade, and Zanzibar became one of the largest slave markets in East Africa until it was closed in 1873. Today the Anglican Christ Church Cathedral stands on the site of the old market, with a memorial and small museum that tell that painful story honestly. It is worth an hour of quiet."
      },
      {
        "type": "p",
        "text": "Zanzibar became a British protectorate, then independent in 1963. After a revolution in 1964, it joined with Tanganyika on the mainland to form Tanzania, though it keeps its own government and a strong sense of identity. Stone Town was named a UNESCO World Heritage Site in 2000 for its unique mix of African, Arab, Indian and European building styles."
      },
      {
        "type": "h2",
        "text": "What Zanzibar is known for"
      },
      {
        "type": "p",
        "text": "Spice first. Zanzibar is often called the Spice Island, and a spice farm tour is one of the best ways to spend a morning. Guides cut open fruits, crush leaves and let you smell cloves, nutmeg, cinnamon, vanilla, lemongrass and black pepper straight from the plant, then usually weave you a hat or a ring out of palm leaves before you leave."
      },
      {
        "type": "p",
        "text": "Then the sea. Traditional wooden dhows with triangular sails still fish and carry cargo along the coast, and at sunset they glide past the beaches like a postcard. The north coast around Nungwi and Kendwa has some of the clearest water in East Africa, and on the east coast the tide goes out so far that women farm seaweed on the exposed sand."
      },
      {
        "type": "p",
        "text": "And music. Taarab, a blend of Swahili poetry with Arabic and Indian melodies, has been played in Zanzibar for over a century. Every February, the Sauti za Busara festival fills the Old Fort with musicians from across the continent. Freddie Mercury, the lead singer of Queen, was born in Stone Town in 1946, and you can still see the house that remembers him."
      },
      {
        "type": "h2",
        "text": "How people live"
      },
      {
        "type": "p",
        "text": "Zanzibari life is relaxed and sociable. In the evenings, men sit on baraza, the stone benches built along the walls of houses, sipping small cups of strong coffee poured from long-spouted brass pots and talking about everything. Women wear colourful kanga cloths, rectangles of printed cotton with a Swahili saying along the border. Choosing a kanga is about the message as much as the pattern: a kanga can carry advice, a joke, or a gentle message for someone in the house."
      },
      {
        "type": "p",
        "text": "Most Zanzibaris are Muslim, and the rhythm of the day follows the calls to prayer. Visitors should cover shoulders and knees in Stone Town and villages. During Ramadan, daytime is quieter and evenings come alive after sunset."
      },
      {
        "type": "quote",
        "text": "“Haba na haba hujaza kibaba.” Little by little fills the measure. (Swahili proverb)"
      },
      {
        "type": "h2",
        "text": "The food"
      },
      {
        "type": "p",
        "text": "Zanzibari food is coastal Swahili cooking with Indian and Arab influence: coconut, rice, seafood and lots of spice."
      },
      {
        "type": "ul",
        "items": [
          "Forodhani Gardens night market: every evening by the seafront, cooks grill seafood, meat skewers and corn under lanterns.",
          "Zanzibar pizza: not really pizza at all, but a thin dough folded around egg, minced meat, onion and cheese, or banana and chocolate, and fried on a griddle.",
          "Urojo: also called Zanzibar mix, a tangy soup with bhajias, potatoes, meat and chutney.",
          "Pilau and biryani: fragrant spiced rice dishes, served at weddings and Friday lunches.",
          "Octopus curry and fish in coconut sauce: simple, fresh and full of flavour.",
          "Mandazi and chai: lightly sweet fried dough with spiced milky tea for breakfast.",
          "Fresh sugarcane juice pressed with ginger and lime, sold from street carts."
        ]
      },
      {
        "type": "h2",
        "text": "The language"
      },
      {
        "type": "p",
        "text": "Swahili, or Kiswahili, is one of Africa’s great languages. It is official in Tanzania and Kenya, widely used in Uganda, and spoken across the Democratic Republic of the Congo, Rwanda, Burundi and beyond. The Zanzibar dialect, Kiunguja, became the basis of standard Swahili, so learning here is learning from the source. Swahili is a Bantu language that absorbed many words from Arabic and other languages of the Indian Ocean, which is why “kitabu” (book) and “safari” (journey) sound familiar."
      },
      {
        "type": "p",
        "text": "Respect is important in greetings. Younger people greet elders with “Shikamoo”, meaning I hold your feet, and the elder answers “Marahaba”."
      },
      {
        "type": "ul",
        "items": [
          "Jambo / Hujambo: Hello. Reply: Sijambo.",
          "Habari za asubuhi?: Good morning, what news? Reply: Nzuri (Good).",
          "Shikamoo: respectful greeting to an elder. Reply: Marahaba.",
          "Asante sana: Thank you very much. Karibu: Welcome, or you’re welcome.",
          "Pole: Sorry (also said when someone is tired or has had bad luck).",
          "Bei gani?: How much? Pole pole: Slowly, take it easy."
        ]
      },
      {
        "type": "h2",
        "text": "Places to see"
      },
      {
        "type": "ul",
        "items": [
          "Stone Town lanes: get lost on purpose, then find the Old Fort and the seafront.",
          "Christ Church Cathedral and the slave market memorial.",
          "Darajani Market: fish, fruit, spices and daily life in full colour.",
          "Jozani Forest: home to the rare red colobus monkey, found only in Zanzibar.",
          "Prison Island: a short boat ride to meet giant tortoises.",
          "Nungwi and Kendwa beaches in the north for sunsets and dhow trips."
        ]
      },
      {
        "type": "callout",
        "title": "Before you go",
        "text": "Learn “Shikamoo” for elders and “Asante sana” for everyone else, and you will be smiled at all day. Zualingo’s Swahili course covers these greetings, and you can ask people who live in Stone Town about the best night to visit Forodhani."
      }
    ]
  },
  {
    "slug": "kwazulu-natal-beadwork-bunny-chow-and-sawubona",
    "title": "KwaZulu-Natal: beadwork, bunny chow and the meaning of Sawubona",
    "excerpt": "The Zulu kingdom, the Drakensberg mountains, a coastline of warm surf, colours that carry messages and a greeting that says “I see you”. A deep look at Zulu history, life, food and language.",
    "category": "Southern Africa",
    "date": "2026-11-12",
    "author": "Zualingo Team",
    "image": {
      "pexels": 30333025,
      "alt": "Zulu women in traditional beadwork dancing together"
    },
    "body": [
      {
        "type": "p",
        "text": "In isiZulu, you do not just say hello. You say “Sawubona”, which means “I see you”. The reply is “Yebo, sawubona”: yes, I see you too. It is a small exchange, but it carries a big idea. Before anything else, you recognise the other person. That idea runs right through Zulu culture, and through KwaZulu-Natal, the province on South Africa’s east coast that the Zulu people call home."
      },
      {
        "type": "p",
        "text": "KwaZulu-Natal is a place of big contrasts. There are the warm Indian Ocean beaches of Durban, rolling green hills dotted with round homesteads, the dramatic peaks of the Drakensberg, and game reserves where you can see rhinos, elephants and lions. It is also home to one of Africa’s most famous kingdoms."
      },
      {
        "type": "h2",
        "text": "The rise of the Zulu kingdom"
      },
      {
        "type": "p",
        "text": "In the early 1800s, the Zulu were one of many small clans in the region. Under the leadership of Shaka kaSenzangakhona, who became king around 1816, they grew into a powerful kingdom. Shaka reorganised the army, introduced new fighting methods and brought many neighbouring groups under Zulu rule. His story is still told and debated today, as a military genius, a nation builder and a ruler of his time."
      },
      {
        "type": "p",
        "text": "In 1879, British forces invaded the Zulu kingdom. At the Battle of Isandlwana, the Zulu army defeated a large British force, one of the heaviest defeats Britain suffered in a colonial war. The British later won the war, but Isandlwana remains a powerful symbol of Zulu courage, and the battlefield is a moving place to visit. The Zulu monarchy continues today as a respected cultural institution."
      },
      {
        "type": "p",
        "text": "KwaZulu-Natal’s history also includes the large Indian community of Durban, whose ancestors began arriving in 1860 to work on sugar plantations. Mahatma Gandhi lived in the province for years as a young lawyer, and it was at Pietermaritzburg station in 1893 that he was thrown off a train for refusing to leave a first-class carriage, a moment that shaped his life’s work."
      },
      {
        "type": "h2",
        "text": "What the Zulu are known for"
      },
      {
        "type": "p",
        "text": "Beadwork is one of the most beautiful Zulu traditions. Glass beads are woven into necklaces, belts and panels, and the colours and patterns can carry meaning. Traditionally, a young woman might make a beaded piece for someone she loves, with colours speaking for her: white for pure love, for example, or other colours for longing or warning, depending on the pattern and the region. People sometimes call them love letters."
      },
      {
        "type": "p",
        "text": "Dance and song are everywhere. Indlamu is a high-kicking warrior dance, where dancers lift one leg high and stamp it down with force. Isicathamiya is a soft, tight harmony style of a cappella singing, made world-famous by Ladysmith Black Mambazo. And Durban gave the world gqom, a dark, heavy electronic dance music that started in the townships and now plays in clubs around the globe."
      },
      {
        "type": "p",
        "text": "Each year, usually around September, thousands of young women in traditional dress gather at the royal palace for Umkhosi woMhlanga, the Reed Dance, where they present reeds to the king in a celebration of culture and community."
      },
      {
        "type": "h2",
        "text": "How people live"
      },
      {
        "type": "p",
        "text": "Ubuntu is the idea at the heart of daily life. It is often explained with the Zulu saying “Umuntu ngumuntu ngabantu”: a person is a person through other people. Family, neighbours and community come first, and visitors are expected to greet everyone and accept what is offered."
      },
      {
        "type": "quote",
        "text": "“Umuntu ngumuntu ngabantu.” A person is a person through other people. (Zulu saying)"
      },
      {
        "type": "p",
        "text": "In the cities, life looks like modern South Africa anywhere: taxis, malls, football and long weekends at the beach. But many families keep close ties to rural homesteads, returning for weddings, funerals and ceremonies. Weekends often mean shisa nyama, “burn the meat”: you choose your meat at a butchery, they grill it on an open fire, and everyone eats together with music playing."
      },
      {
        "type": "h2",
        "text": "The food"
      },
      {
        "type": "ul",
        "items": [
          "Bunny chow: Durban’s most famous dish. A loaf of bread is hollowed out and filled with hot curry, and the piece of bread you removed is used to scoop it. It was born in Durban’s Indian community.",
          "Durban curry: red, fiery and deeply spiced, usually with mutton, chicken or beans.",
          "Phuthu and amasi: crumbly maize porridge mixed with thick, sour fermented milk. Simple, filling and very Zulu.",
          "Chakalaka: a spicy relish of tomatoes, onions, beans and peppers, served with almost everything at a braai.",
          "Shisa nyama meats with pap: grilled beef, chicken and boerewors sausage with stiff maize porridge.",
          "Amadumbe: a starchy root similar to taro, boiled or roasted as a side."
        ]
      },
      {
        "type": "h2",
        "text": "The language"
      },
      {
        "type": "p",
        "text": "IsiZulu is the most widely spoken home language in South Africa, and it is understood far beyond KwaZulu-Natal. It is a Bantu language with clicks, sounds borrowed long ago from neighbouring Khoisan languages. In writing, c is a dental click (like a soft “tsk”), q is a sharp pop from the roof of the mouth, and x is a click from the side of the mouth, like calling a horse."
      },
      {
        "type": "ul",
        "items": [
          "Sawubona: Hello, I see you (to one person). Sanibonani: to a group.",
          "Yebo: Yes. Cha: No.",
          "Unjani?: How are you? Reply: Ngiyaphila (I’m fine).",
          "Ngiyabonga: Thank you.",
          "Malini?: How much is it?",
          "Hamba kahle: Go well (said to someone leaving). Sala kahle: Stay well (said by the one leaving)."
        ]
      },
      {
        "type": "h2",
        "text": "Places to see"
      },
      {
        "type": "ul",
        "items": [
          "The Drakensberg (uKhahlamba): huge mountains, hiking trails and ancient San rock art.",
          "Isandlwana battlefield: guided tours tell the story from both sides.",
          "Durban’s Golden Mile: beaches, surfers and the promenade at sunrise.",
          "Victoria Street Market in Durban: spices, curry mixes and crafts.",
          "iSimangaliso Wetland Park: lakes, beaches, hippos and crocodiles.",
          "The Valley of a Thousand Hills: rolling views and cultural villages."
        ]
      },
      {
        "type": "callout",
        "title": "Before you go",
        "text": "Practise your clicks, and when someone greets you with “Sawubona”, answer with a smile and “Yebo, sawubona”. Zualingo’s Zulu course includes audio for the clicks, and you can ask locals in Durban where to find the best bunny chow."
      }
    ]
  },
  {
    "slug": "ethiopia-coffee-rock-churches-and-a-calendar-of-its-own",
    "title": "Ethiopia: coffee, rock churches and a calendar of its own",
    "excerpt": "Churches carved down into solid rock, the coffee ceremony that slows every day, an alphabet of its own and a New Year in September. Ethiopia’s history, people, food and Amharic, up close.",
    "category": "East Africa",
    "date": "2026-11-08",
    "author": "Zualingo Team",
    "image": {
      "pexels": 7438884,
      "alt": "A family visiting one of the rock-hewn churches of Lalibela"
    },
    "body": [
      {
        "type": "p",
        "text": "In an Ethiopian home, coffee is not something you grab on the way out. It is a ceremony. A woman spreads fresh grass on the floor, lights frankincense, and roasts green coffee beans in a flat pan over charcoal, shaking them until they crackle and shine. She walks the smoking pan around the room so everyone can breathe in the smell. The beans are ground by hand, brewed in a clay pot called a jebena, and poured from a height into tiny cups. Popcorn is passed around. Then the whole thing is done again. And again."
      },
      {
        "type": "p",
        "text": "The three rounds have names: abol, tona and bereka, the last one meaning blessing. The ceremony can take an hour or more, and that is the point. It is time for neighbours to talk, for news to be shared and for problems to be solved. If you understand the coffee ceremony, you understand a lot about Ethiopia."
      },
      {
        "type": "h2",
        "text": "An ancient and independent country"
      },
      {
        "type": "p",
        "text": "Ethiopia has one of the longest recorded histories in the world. The kingdom of Aksum, in the north, was a major trading power about two thousand years ago, minting its own coins and raising enormous carved stone obelisks, called stelae, that still stand today. In the 4th century, King Ezana adopted Christianity, making Aksum one of the earliest Christian kingdoms anywhere."
      },
      {
        "type": "p",
        "text": "In the 12th and 13th centuries, during the reign of King Lalibela, eleven churches were carved straight down into solid volcanic rock in the town that now carries his name. The most famous, Bete Giyorgis (the Church of Saint George), is shaped like a cross and sits in a deep pit, cut from a single block of stone. Standing at the edge and looking down at it is something you never forget. The churches are still used for worship today."
      },
      {
        "type": "p",
        "text": "Later, emperors built castles at Gondar in the 1600s, and in 1896 at the Battle of Adwa, the Ethiopian army under Emperor Menelik II defeated an invading Italian force. Adwa is celebrated across Africa as a symbol of resistance. Ethiopia was occupied by Italy from 1936 to 1941, but it was never colonised in the way most of Africa was, and that independence is a deep source of national pride. Today Addis Ababa, the capital, is home to the headquarters of the African Union."
      },
      {
        "type": "h2",
        "text": "What Ethiopia is known for"
      },
      {
        "type": "p",
        "text": "Coffee, above all. Coffee arabica grows wild in the highland forests of south-western Ethiopia, and a well-loved legend says a goat herder named Kaldi noticed his goats dancing after eating red coffee cherries. Whether or not Kaldi was real, Ethiopia is widely seen as the birthplace of coffee, and its beans from regions like Sidamo, Yirgacheffe and Harar are prized around the world."
      },
      {
        "type": "p",
        "text": "Ethiopia also runs on its own calendar. The Ethiopian calendar has twelve months of 30 days plus a short thirteenth month of five or six days, and it is roughly seven to eight years behind the Gregorian calendar. New Year, Enkutatash, falls in September, after the rainy season, when yellow meskel daisies cover the hills. Later in September comes Meskel, when huge bonfires called demera are lit across the country. In January, Timket, the Ethiopian Orthodox celebration of Epiphany, fills the streets with priests in brightly coloured robes and crowds dressed in white."
      },
      {
        "type": "p",
        "text": "And Ethiopia is known for running. In 1960 Abebe Bikila won the Olympic marathon in Rome barefoot, the first Olympic gold medal for a Black African athlete, and Ethiopia has produced great distance runners ever since."
      },
      {
        "type": "h2",
        "text": "How people live"
      },
      {
        "type": "p",
        "text": "Ethiopian life is warm and communal. Meals are shared from one large platter, and people show affection by feeding each other: a friend wraps a bite of food in injera and places it directly in your mouth. This is called gursha, and the bigger the bite, the bigger the friendship. Many Orthodox Christians fast on Wednesdays and Fridays and during longer fasting seasons, which is why Ethiopian cooking has so many rich vegan dishes."
      },
      {
        "type": "p",
        "text": "Music and dance are full of energy. Eskista is a dance focused on the shoulders and neck, moving in rhythms that look impossible until you try. In the 1960s and 70s, musicians like Mulatu Astatke created Ethio-jazz, a sound that is now loved worldwide."
      },
      {
        "type": "quote",
        "text": "“Kes be kes, enkulal be egru yihedal.” Little by little, an egg will walk on its own legs. (Amharic proverb)"
      },
      {
        "type": "h2",
        "text": "The food"
      },
      {
        "type": "p",
        "text": "Everything starts with injera, a large, spongy, slightly sour flatbread made from teff, a tiny grain native to Ethiopia. Injera is both the plate and the cutlery: stews are spooned on top, and you tear pieces with your right hand to pick up the food."
      },
      {
        "type": "ul",
        "items": [
          "Doro wat: a deep red chicken stew cooked slowly with onions, spiced butter and berbere, a spice blend of chillies, fenugreek and more. Served with hard-boiled eggs, especially at holidays.",
          "Tibs: sautéed pieces of meat with onions, peppers and rosemary, often brought to the table sizzling.",
          "Kitfo: minced beef seasoned with spiced butter and mitmita chilli powder, served raw or lightly cooked.",
          "Shiro: a smooth, comforting stew made from chickpea or broad bean flour, a daily favourite.",
          "Beyaynetu: a colourful platter of many small vegan dishes on injera, perfect on fasting days.",
          "Tej: a honey wine, sweet and strong, served in round-bottomed glass flasks."
        ]
      },
      {
        "type": "h2",
        "text": "The language"
      },
      {
        "type": "p",
        "text": "Amharic is the working language of Ethiopia’s federal government and is spoken by tens of millions of people. It is a Semitic language, related to Arabic and Hebrew, and it is written in its own script called fidel, which comes from the ancient Ge’ez language. Each character stands for a consonant plus a vowel, so instead of an alphabet of letters, Amharic has a large set of syllables. It looks complex at first, but the system is very regular once you see the pattern."
      },
      {
        "type": "ul",
        "items": [
          "Selam: Hello (and peace).",
          "Tena yistilign: a formal hello, literally “may health be given to you”.",
          "Endet neh? / Endet nesh?: How are you? (to a man / to a woman). Reply: Dehna (Fine).",
          "Ameseginalehu: Thank you.",
          "Ishi: OK.",
          "Sint new?: How much is it?",
          "Ciao: yes, many Ethiopians say this as goodbye, a small leftover from Italian times."
        ]
      },
      {
        "type": "h2",
        "text": "Places to see"
      },
      {
        "type": "ul",
        "items": [
          "Lalibela: the rock-hewn churches, best visited with a local guide.",
          "Addis Ababa: the National Museum, home to the famous fossil skeleton known as Lucy, and Merkato, one of Africa’s biggest open markets.",
          "Gondar: the royal castles of the 1600s.",
          "Aksum: the giant stelae and the ruins of an ancient kingdom.",
          "The Simien Mountains: deep canyons and troops of gelada monkeys.",
          "Lake Tana: island monasteries and the source of the Blue Nile."
        ]
      },
      {
        "type": "callout",
        "title": "Before you go",
        "text": "If you are invited to a coffee ceremony, stay for all three cups. Leaving early can seem rude, and the third cup is the blessing. Zualingo’s Amharic course teaches the greetings and the fidel script step by step, and you can ask people in Addis about the best time to see Timket or Meskel."
      }
    ]
  }
];

export const findPost = (slug: string) => posts.find((p) => p.slug === slug);

/** Rough reading time based on ~220 words per minute. */
export function readingTime(post: Post) {
  const words = post.body
    .map((b) => ('text' in b ? b.text : 'items' in b ? b.items.join(' ') : '') + ('title' in b ? ` ${b.title}` : ''))
    .join(' ')
    .split(/\s+/).length;
  return Math.max(1, Math.round(words / 220));
}

export const formatDate = (iso: string) =>
  new Date(`${iso}T12:00:00`).toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' });
