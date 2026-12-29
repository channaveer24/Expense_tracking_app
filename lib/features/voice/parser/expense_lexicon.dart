/// Where an expense belongs: one of [kCategories] plus Need / Want.
typedef Label = (String category, String type);

/// What each word means for the budget. The rule of thumb:
///   • a meal            -> Personal, Need   (you have to eat)
///   • tea, snacks, soda -> Misc, Want       (you could have skipped it)
///   • raw groceries     -> Housing, Need
/// Entries are separated by "|". Plurals are matched automatically.
const Map<Label, String> _groups = {
  // ---------------------------------------------------------------- food
  ('Personal', 'Need'): 'food|meal|lunch|dinner|breakfast|brunch|supper|tiffin|thali|canteen|mess|mess bill|'
      'hotel food|restaurant|swiggy|zomato|food order|parcel|khana|nashta|oota|thindi|'
      'biryani|biriyani|pulao|fried rice|egg rice|lemon rice|curd rice|jeera rice|noodles|manchurian|'
      'dosa|masala dosa|idli|vada|upma|poha|puri|poori|parotta|paratha|roti|naan|kulcha|chole bhature|'
      'curry|paneer butter masala|butter chicken|chicken curry|chicken fry|kebab|tandoori|shawarma|omelette|'
      'sandwich|pizza|burger|pasta|momos|roll|salad|soup|pav bhaji|'
      // body, clothes, daily care
      'toothbrush|tooth brush|toothpaste|tooth paste|soap|shampoo|conditioner|face wash|hair oil|body wash|'
      'haircut|hair cut|salon|barber|shaving|razor|trimmer|deodorant|cream|moisturizer|sunscreen|lotion|comb|'
      'sanitary pads|pads|tissue|towel|handkerchief|umbrella|raincoat|'
      'clothes|clothing|dress|shirt|t-shirt|t shirt|tshirt|pant|trouser|jeans|kurta|saree|jacket|sweater|hoodie|'
      'innerwear|underwear|socks|shoes|slippers|sandals|chappal|footwear|belt|wallet|tailor|stitching|'
      'laundry|ironing|dry cleaning|dry clean|gym|gym membership|gym fees|protein|protein powder|yoga|spectacles|glasses',
  // ------------------------------------------------------ small treats etc.
  ('Misc', 'Want'): 'tea|chai|coffee|green tea|snack|cigarette|smoke|gutka|paan|beedi|'
      'chocolate|juice|milkshake|milk shake|lassi|buttermilk|coke|cocacola|coca cola|pepsi|sprite|thums up|'
      'cool drink|soft drink|cold drink|soda|red bull|energy drink|coconut water|tender coconut|'
      'chips|biscuit|cookie|ice cream|icecream|kulfi|chewing gum|chewinggum|candy|sweets|mithai|dessert|'
      'cake|pastry|donut|gulab jamun|laddu|jalebi|samosa|pakora|bajji|bonda|kachori|puff|'
      'pani puri|panipuri|gol gappa|bhel puri|sev puri|chaat|vada pav|popcorn|french fries|fries|maggi|t&c|tnc|'
      'gift|birthday gift|wedding gift|toy|flowers|bouquet|sticker|decoration|lottery|tip',
  ('Personal', 'Want'): 'perfume|makeup|lipstick|cosmetics|nail polish|spa|massage|facial|tattoo|'
      'jewellery|jewelry|necklace|earrings|bracelet|bangle|sunglasses|handbag|watch|smartwatch',
  // --------------------------------------------------------------- travel
  ('Transportation', 'Need'): 'metro|metro card|metro recharge|metro card recharge|cab|auto|uber|ola|rapido|bus|bus pass|bus ticket|'
      'train|train ticket|taxi|flight|flight ticket|parking|bike parking|toll|fastag|fastag recharge|fare|travel|rickshaw|'
      'ferry|commute|namma yatri|car|car service|car wash|car rental|driver',
  ('Bike', 'Need'): 'petrol|fuel|diesel|bike|bike service|bike servicing|bike wash|bike insurance|bike repair|servicing|puncture|helmet|'
      'tyre|tire|engine oil|scooty|scooter|brake|chain lube|mechanic|pollution certificate',
  // ----------------------------------------------------------------- home
  ('Housing', 'Need'): 'rent|house rent|home rent|room rent|pg|pg rent|hostel|hostel fees|maintenance|maid|cook salary|'
      'curd|milk|vegetable|veggie|sabzi|tharkari|masala|grocery|groceries|kirana|ration|provisions|supermarket|chapati|rice|'
      'dal|atta|wheat|ragi|egg|bread|fruit|apple|banana|mango|orange|grapes|water|water can|water bottle|'
      'cylinder|gas cylinder|gas|onion|tomato|potato|garlic|ginger|chilli|coriander|carrot|lemon|oil|cooking oil|'
      'ghee|sugar|salt|paneer|butter|flour|cheese|jam|honey|coconut|cashew|almonds|dry fruits|tea powder|coffee powder|'
      'chicken|mutton|fish|prawns|meat|doodh|haalu|dmart|big basket|bigbasket|blinkit|zepto|instamart|jiomart|'
      'detergent|washing powder|dishwash|phenyl|broom|mop|garbage bags|agarbatti|pooja items',
  // -------------------------------------------------------------- medical
  ('Medical', 'Need'): 'medicine|tablet|doctor|doctor fees|hospital|hospital bill|pharmacy|clinic|checkup|check up|health checkup|'
      'lab test|blood test|medical|injection|chemist|dentist|dental|syrup|bandage|ointment|vaccine|scan|x-ray|x ray|'
      'physiotherapy|consultation|surgery|health insurance|medical insurance|vitamins|dawai|eye drops|eye test',
  // -------------------------------------------------------- entertainment
  ('Entertainment', 'Want'): 'movie|movie ticket|cinema|theatre|netflix|prime|amazon prime|hotstar|jiohotstar|ott|spotify|'
      'youtube premium|game|concert|party|outing|trip|tour|vacation|holiday|resort|picnic|cricket|turf|bowling|'
      'beer|wine|whisky|whiskey|vodka|rum|alcohol|drinks|liquor|pub|bar|club|playstation|zoo|museum|amusement park|subscription',
  // ------------------------------------------------------------ utilities
  ('Utilities', 'Need'): 'electricity|electricity bill|current bill|power bill|water bill|wifi|wi-fi|wi fi|wifi bill|internet|'
      'broadband|recharge|mobile recharge|phone recharge|phone bill|mobile bill|postpaid|prepaid|bill|table|chair|furniture|bed|'
      'mattress|pillow|bedsheet|blanket|curtain|bucket|mug|dth|dth recharge|gas bill|bulb|fan|tube light|battery|batteries|charger|cable|'
      'extension board|plumber|electrician|carpenter|repair|cooker|utensils|gas stove|mixer|iron box|fridge|washing machine|'
      'courier|xerox|photocopy|printout|print out|passport|loan|emi|tax|bank charges|fine|challan',
  // ----------------------------------------------------------- investment
  ('Investment', 'Need'): 'book|course|online course|lamp|table lamp|stock|shares|sip|mutual fund|gold|silver|fd|rd|ppf|nps|'
      'laptop|udemy|coursera|certification|notebook|headphones|earphones|earbuds|keyboard|mouse|monitor|stationery|pen|pencil|'
      'school fees|college fees|tuition|tuition fees|exam fees|coaching|fees|insurance|life insurance|lic|life insurance premium|premium',
};

/// Words (singular) too vague to decide anything while a clearer one is around:
/// "electricity bill at the restaurant", "ticket for the movie".
const Set<String> kWeakWords = {'bill', 'ticket', 'fee', 'recharge', 'repair', 'subscription', 'premium', 'fare', 'parcel', 'tip', 'travel'};

final Map<String, Label> kLexicon = {
  for (final g in _groups.entries)
    for (final w in g.value.split('|')) w: g.key,
  'ticket': ('Transportation', 'Need'),
};

/// Real words that speech recognisers and quick typing put in place of an
/// expense word. Ordinary misspellings are handled by the spelling
/// corrector; only list words here that it cannot or should not guess.
const Map<String, String> kSoundsLike = {
  'patrol': 'petrol',
  'tee': 'tea',
  'diner': 'dinner',
  'chay': 'chai',
  'cofee': 'coffee',
  'idly': 'idli',
  'idlis': 'idli',
  'dosai': 'dosa',
  'blinket': 'blinkit',
  'swingy': 'swiggy',
  'somato': 'zomato',
  'chapathi': 'chapati',
  'briyani': 'biryani',
  'biriyani': 'biryani',
  'break fast': 'breakfast',
  'brake fast': 'breakfast',
  'gas cylender': 'gas cylinder',
  'medical shop': 'medical',
};
