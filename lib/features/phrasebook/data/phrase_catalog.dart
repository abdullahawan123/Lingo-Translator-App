import '../domain/phrase.dart';

/// The built-in phrases behind Situations and the Phrasebook.
///
/// This data ships with the app, so the whole feature works with no network,
/// no account and no API cost. Phrases are written as a traveller would
/// actually say them, and the "natural" variants are hand-written alternatives,
/// not machine output.
class PhraseCatalog {
  const PhraseCatalog._();

  static const PhraseCategory travel = PhraseCategory(
    id: 'travel',
    name: 'Travel',
    emoji: '✈️',
    description: 'Airports, borders and getting around',
  );
  static const PhraseCategory hotel = PhraseCategory(
    id: 'hotel',
    name: 'Hotel',
    emoji: '🏨',
    description: 'Checking in, rooms and requests',
  );
  static const PhraseCategory restaurant = PhraseCategory(
    id: 'restaurant',
    name: 'Restaurant',
    emoji: '🍽️',
    description: 'Ordering, allergies and paying',
  );
  static const PhraseCategory transport = PhraseCategory(
    id: 'transport',
    name: 'Transport',
    emoji: '🚕',
    description: 'Taxis, trains and buses',
  );
  static const PhraseCategory shopping = PhraseCategory(
    id: 'shopping',
    name: 'Shopping',
    emoji: '🛍️',
    description: 'Prices, sizes and paying',
  );
  static const PhraseCategory health = PhraseCategory(
    id: 'health',
    name: 'Health',
    emoji: '🏥',
    description: 'Pharmacies and feeling unwell',
  );
  static const PhraseCategory emergency = PhraseCategory(
    id: 'emergency',
    name: 'Emergency',
    emoji: '🆘',
    description: 'Short phrases for urgent moments',
  );
  static const PhraseCategory work = PhraseCategory(
    id: 'work',
    name: 'Work',
    emoji: '💼',
    description: 'Meetings and introductions',
  );
  static const PhraseCategory everyday = PhraseCategory(
    id: 'everyday',
    name: 'Everyday',
    emoji: '👋',
    description: 'Greetings and small essentials',
  );
  static const PhraseCategory social = PhraseCategory(
    id: 'social',
    name: 'Social',
    emoji: '💬',
    description: 'Meeting people and making plans',
  );

  static const List<PhraseCategory> categories = <PhraseCategory>[
    everyday,
    travel,
    restaurant,
    hotel,
    transport,
    shopping,
    health,
    emergency,
    social,
    work,
  ];

  /// Categories surfaced on the home screen, in this order.
  static const List<PhraseCategory> featured = <PhraseCategory>[
    travel,
    restaurant,
    hotel,
    emergency,
  ];

  static const List<Phrase> phrases = <Phrase>[
    // ── Everyday ──────────────────────────────────────────────────────────
    Phrase(id: 'ev_hello', categoryId: 'everyday', text: 'Hello!'),
    Phrase(id: 'ev_thanks', categoryId: 'everyday', text: 'Thank you very much.'),
    Phrase(id: 'ev_please', categoryId: 'everyday', text: 'Please.'),
    Phrase(id: 'ev_sorry', categoryId: 'everyday', text: 'Sorry, excuse me.'),
    Phrase(
      id: 'ev_no_language',
      categoryId: 'everyday',
      text: "I don't speak your language well.",
      naturalText: "I'm sorry, I only speak a little of your language.",
    ),
    Phrase(
      id: 'ev_repeat',
      categoryId: 'everyday',
      text: 'Please say that again slowly.',
      naturalText: 'Could you repeat that a bit more slowly, please?',
    ),
    Phrase(
      id: 'ev_understand',
      categoryId: 'everyday',
      text: "I don't understand.",
      naturalText: "I'm sorry, I didn't catch that.",
    ),
    Phrase(
      id: 'ev_write',
      categoryId: 'everyday',
      text: 'Please write it down.',
      naturalText: 'Would you mind writing that down for me?',
    ),
    Phrase(id: 'ev_yes', categoryId: 'everyday', text: 'Yes, that\'s right.'),
    Phrase(id: 'ev_no', categoryId: 'everyday', text: 'No, thank you.'),
    Phrase(
      id: 'ev_toilet',
      categoryId: 'everyday',
      text: 'Where is the toilet?',
      naturalText: 'Excuse me, where can I find the toilet?',
    ),
    Phrase(id: 'ev_goodbye', categoryId: 'everyday', text: 'Goodbye, have a nice day.'),

    // ── Travel ────────────────────────────────────────────────────────────
    Phrase(
      id: 'tr_airport',
      categoryId: 'travel',
      text: 'Where is the nearest airport?',
      naturalText: 'Could you tell me how to get to the airport?',
    ),
    Phrase(id: 'tr_gate', categoryId: 'travel', text: 'Which gate is my flight?'),
    Phrase(
      id: 'tr_delayed',
      categoryId: 'travel',
      text: 'Is the flight delayed?',
      naturalText: 'Do you know if the flight is running on time?',
    ),
    Phrase(id: 'tr_luggage', categoryId: 'travel', text: 'Where do I collect my luggage?'),
    Phrase(
      id: 'tr_lost_bag',
      categoryId: 'travel',
      text: 'My bag did not arrive.',
      naturalText: "I'm afraid my bag hasn't arrived. Who can help me?",
    ),
    Phrase(id: 'tr_passport', categoryId: 'travel', text: 'Here is my passport.'),
    Phrase(id: 'tr_tourist', categoryId: 'travel', text: 'I am here on holiday.'),
    Phrase(id: 'tr_days', categoryId: 'travel', text: 'I am staying for one week.'),
    Phrase(
      id: 'tr_wifi',
      categoryId: 'travel',
      text: 'Is there free wifi here?',
      naturalText: 'Do you have wifi I could use?',
    ),
    Phrase(id: 'tr_sim', categoryId: 'travel', text: 'Where can I buy a SIM card?'),
    Phrase(id: 'tr_atm', categoryId: 'travel', text: 'Where is the nearest cash machine?'),
    Phrase(
      id: 'tr_help_lost',
      categoryId: 'travel',
      text: 'I am lost. Can you help me?',
      naturalText: "I think I'm lost — could you point me in the right direction?",
    ),

    // ── Restaurant ────────────────────────────────────────────────────────
    Phrase(
      id: 'rs_table',
      categoryId: 'restaurant',
      text: 'A table for two, please.',
      naturalText: 'Do you have a table for two?',
    ),
    Phrase(id: 'rs_menu', categoryId: 'restaurant', text: 'Could I see the menu, please?'),
    Phrase(
      id: 'rs_recommend',
      categoryId: 'restaurant',
      text: 'What do you recommend?',
      naturalText: "What's good here?",
    ),
    Phrase(id: 'rs_vegetarian', categoryId: 'restaurant', text: 'I am vegetarian.'),
    Phrase(id: 'rs_vegan', categoryId: 'restaurant', text: 'I am vegan.'),
    Phrase(
      id: 'rs_nuts',
      categoryId: 'restaurant',
      text: 'Does this contain nuts?',
      naturalText: 'I have a nut allergy. Is this safe for me to eat?',
    ),
    Phrase(id: 'rs_gluten', categoryId: 'restaurant', text: 'Does this contain gluten?'),
    Phrase(id: 'rs_spicy', categoryId: 'restaurant', text: 'Is this dish spicy?'),
    Phrase(id: 'rs_water', categoryId: 'restaurant', text: 'A glass of water, please.'),
    Phrase(
      id: 'rs_order',
      categoryId: 'restaurant',
      text: 'I would like to order this one.',
      naturalText: "I'll have this one, please.",
    ),
    Phrase(
      id: 'rs_bill',
      categoryId: 'restaurant',
      text: 'Can I have the bill?',
      naturalText: 'Could we get the bill when you have a moment?',
    ),
    Phrase(id: 'rs_card', categoryId: 'restaurant', text: 'Can I pay by card?'),
    Phrase(id: 'rs_delicious', categoryId: 'restaurant', text: 'That was delicious, thank you.'),

    // ── Hotel ─────────────────────────────────────────────────────────────
    Phrase(id: 'ht_reservation', categoryId: 'hotel', text: 'I have a reservation.'),
    Phrase(
      id: 'ht_checkin',
      categoryId: 'hotel',
      text: 'I would like to check in.',
      naturalText: "I'd like to check in, please.",
    ),
    Phrase(id: 'ht_checkout_time', categoryId: 'hotel', text: 'What time is checkout?'),
    Phrase(
      id: 'ht_room_key',
      categoryId: 'hotel',
      text: 'Can I get another room key?',
      naturalText: 'Could I have a second key card, please?',
    ),
    Phrase(
      id: 'ht_book_room',
      categoryId: 'hotel',
      text: 'Give me one room.',
      naturalText: "I'd like to book a room, please.",
    ),
    Phrase(id: 'ht_luggage_store', categoryId: 'hotel', text: 'Can I leave my luggage here?'),
    Phrase(id: 'ht_breakfast', categoryId: 'hotel', text: 'What time is breakfast?'),
    Phrase(
      id: 'ht_ac',
      categoryId: 'hotel',
      text: 'The air conditioning is not working.',
      naturalText: "The air conditioning doesn't seem to be working.",
    ),
    Phrase(id: 'ht_hot_water', categoryId: 'hotel', text: 'There is no hot water.'),
    Phrase(id: 'ht_towels', categoryId: 'hotel', text: 'Could I have more towels?'),
    Phrase(id: 'ht_quiet_room', categoryId: 'hotel', text: 'Could I have a quieter room?'),
    Phrase(id: 'ht_late_checkout', categoryId: 'hotel', text: 'Is late checkout possible?'),

    // ── Transport ─────────────────────────────────────────────────────────
    Phrase(id: 'tp_station', categoryId: 'transport', text: 'Where is the train station?'),
    Phrase(id: 'tp_bus_stop', categoryId: 'transport', text: 'Where is the bus stop?'),
    Phrase(
      id: 'tp_take_me',
      categoryId: 'transport',
      text: 'Please take me to this address.',
      naturalText: 'Could you take me to this address, please?',
    ),
    Phrase(id: 'tp_how_much_ride', categoryId: 'transport', text: 'How much is the fare?'),
    Phrase(id: 'tp_meter', categoryId: 'transport', text: 'Please use the meter.'),
    Phrase(id: 'tp_ticket', categoryId: 'transport', text: 'One ticket, please.'),
    Phrase(id: 'tp_return_ticket', categoryId: 'transport', text: 'A return ticket, please.'),
    Phrase(
      id: 'tp_which_platform',
      categoryId: 'transport',
      text: 'Which platform is it?',
      naturalText: 'Which platform does it leave from?',
    ),
    Phrase(id: 'tp_next_train', categoryId: 'transport', text: 'When is the next train?'),
    Phrase(id: 'tp_stop_here', categoryId: 'transport', text: 'Please stop here.'),
    Phrase(id: 'tp_how_long', categoryId: 'transport', text: 'How long does it take?'),
    Phrase(id: 'tp_walk', categoryId: 'transport', text: 'Can I walk there?'),

    // ── Shopping ──────────────────────────────────────────────────────────
    Phrase(id: 'sh_how_much', categoryId: 'shopping', text: 'How much does this cost?'),
    Phrase(
      id: 'sh_cheaper',
      categoryId: 'shopping',
      text: 'Do you have anything cheaper?',
      naturalText: 'Is there something similar at a lower price?',
    ),
    Phrase(id: 'sh_try_on', categoryId: 'shopping', text: 'Can I try this on?'),
    Phrase(id: 'sh_size', categoryId: 'shopping', text: 'Do you have this in another size?'),
    Phrase(id: 'sh_colour', categoryId: 'shopping', text: 'Do you have another colour?'),
    Phrase(id: 'sh_card', categoryId: 'shopping', text: 'Do you accept cards?'),
    Phrase(id: 'sh_receipt', categoryId: 'shopping', text: 'Could I have a receipt?'),
    Phrase(
      id: 'sh_just_looking',
      categoryId: 'shopping',
      text: 'I am just looking, thank you.',
      naturalText: "I'm just browsing, thanks.",
    ),
    Phrase(id: 'sh_take_it', categoryId: 'shopping', text: "I'll take this one."),
    Phrase(id: 'sh_return', categoryId: 'shopping', text: 'Can I return this?'),
    Phrase(id: 'sh_open_hours', categoryId: 'shopping', text: 'What time do you close?'),
    Phrase(id: 'sh_bag', categoryId: 'shopping', text: 'Could I have a bag, please?'),

    // ── Health ────────────────────────────────────────────────────────────
    Phrase(id: 'he_pharmacy', categoryId: 'health', text: 'Where is the nearest pharmacy?'),
    Phrase(
      id: 'he_unwell',
      categoryId: 'health',
      text: 'I do not feel well.',
      naturalText: "I'm not feeling well.",
    ),
    Phrase(id: 'he_headache', categoryId: 'health', text: 'I have a headache.'),
    Phrase(id: 'he_stomach', categoryId: 'health', text: 'I have a stomach ache.'),
    Phrase(id: 'he_fever', categoryId: 'health', text: 'I have a fever.'),
    Phrase(id: 'he_pain_here', categoryId: 'health', text: 'It hurts here.'),
    Phrase(id: 'he_allergy', categoryId: 'health', text: 'I am allergic to this medicine.'),
    Phrase(id: 'he_medicine', categoryId: 'health', text: 'I need medicine for a cold.'),
    Phrase(id: 'he_prescription', categoryId: 'health', text: 'Here is my prescription.'),
    Phrase(id: 'he_doctor_speak', categoryId: 'health', text: 'Is there a doctor who speaks English?'),
    Phrase(id: 'he_insurance', categoryId: 'health', text: 'I have travel insurance.'),
    Phrase(id: 'he_pregnant', categoryId: 'health', text: 'I am pregnant.'),

    // ── Emergency ─────────────────────────────────────────────────────────
    // Kept short and literal on purpose: these are read aloud or shown to a
    // stranger under stress, so there are no softened variants here.
    Phrase(id: 'em_help', categoryId: 'emergency', text: 'I need help.'),
    Phrase(id: 'em_ambulance', categoryId: 'emergency', text: 'Please call an ambulance.'),
    Phrase(id: 'em_police', categoryId: 'emergency', text: 'Please call the police.'),
    Phrase(id: 'em_doctor', categoryId: 'emergency', text: 'I need a doctor.'),
    Phrase(id: 'em_hospital', categoryId: 'emergency', text: 'Take me to a hospital.'),
    Phrase(id: 'em_lost', categoryId: 'emergency', text: 'I am lost.'),
    Phrase(id: 'em_no_language', categoryId: 'emergency', text: 'I do not speak the local language.'),
    Phrase(id: 'em_stolen', categoryId: 'emergency', text: 'My bag has been stolen.'),
    Phrase(id: 'em_passport_lost', categoryId: 'emergency', text: 'I have lost my passport.'),
    Phrase(id: 'em_embassy', categoryId: 'emergency', text: 'I need to contact my embassy.'),
    Phrase(id: 'em_fire', categoryId: 'emergency', text: 'There is a fire.'),
    Phrase(id: 'em_accident', categoryId: 'emergency', text: 'There has been an accident.'),

    // ── Social ────────────────────────────────────────────────────────────
    Phrase(id: 'so_name', categoryId: 'social', text: 'My name is...'),
    Phrase(id: 'so_your_name', categoryId: 'social', text: 'What is your name?'),
    Phrase(id: 'so_nice_meet', categoryId: 'social', text: 'Nice to meet you.'),
    Phrase(id: 'so_where_from', categoryId: 'social', text: 'Where are you from?'),
    Phrase(id: 'so_i_am_from', categoryId: 'social', text: 'I am from...'),
    Phrase(
      id: 'so_join',
      categoryId: 'social',
      text: 'Would you like to join us?',
      naturalText: "We'd love it if you joined us.",
    ),
    Phrase(id: 'so_drink', categoryId: 'social', text: 'Can I buy you a drink?'),
    Phrase(id: 'so_cheers', categoryId: 'social', text: 'Cheers!'),
    Phrase(id: 'so_photo', categoryId: 'social', text: 'Could you take a photo of us?'),
    Phrase(id: 'so_recommend_place', categoryId: 'social', text: 'What is worth seeing here?'),
    Phrase(id: 'so_contact', categoryId: 'social', text: 'Shall we keep in touch?'),
    Phrase(id: 'so_thanks_evening', categoryId: 'social', text: 'Thank you for a lovely evening.'),

    // ── Work ──────────────────────────────────────────────────────────────
    Phrase(id: 'wk_pleasure', categoryId: 'work', text: 'Pleased to meet you.'),
    Phrase(id: 'wk_card', categoryId: 'work', text: 'Here is my business card.'),
    Phrase(id: 'wk_meeting', categoryId: 'work', text: 'What time is the meeting?'),
    Phrase(
      id: 'wk_send_email',
      categoryId: 'work',
      text: 'I will send you an email.',
      naturalText: "I'll follow up by email.",
    ),
    Phrase(id: 'wk_repeat', categoryId: 'work', text: 'Could you explain that again?'),
    Phrase(id: 'wk_agree', categoryId: 'work', text: 'I agree with that.'),
    Phrase(
      id: 'wk_need_time',
      categoryId: 'work',
      text: 'I need more time to decide.',
      naturalText: "I'd like a little more time to consider it.",
    ),
    Phrase(id: 'wk_price', categoryId: 'work', text: 'What is the price?'),
    Phrase(id: 'wk_deadline', categoryId: 'work', text: 'When is the deadline?'),
    Phrase(id: 'wk_translator', categoryId: 'work', text: 'Do you have an interpreter?'),
    Phrase(id: 'wk_wifi_password', categoryId: 'work', text: 'What is the wifi password?'),
    Phrase(id: 'wk_thanks_time', categoryId: 'work', text: 'Thank you for your time.'),
  ];

  /// Phrases belonging to [categoryId], in catalogue order.
  static List<Phrase> forCategory(String categoryId) => phrases
      .where((Phrase phrase) => phrase.categoryId == categoryId)
      .toList(growable: false);

  static PhraseCategory? categoryById(String id) {
    for (final PhraseCategory category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  static Phrase? byId(String id) {
    for (final Phrase phrase in phrases) {
      if (phrase.id == id) return phrase;
    }
    return null;
  }

  /// Free-text search across every phrase.
  static List<Phrase> search(String query) {
    final String needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const <Phrase>[];
    return phrases.where((Phrase phrase) {
      return phrase.text.toLowerCase().contains(needle) ||
          (phrase.naturalText?.toLowerCase().contains(needle) ?? false);
    }).toList(growable: false);
  }
}
