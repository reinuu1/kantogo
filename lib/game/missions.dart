/// Definițiile misiunilor: zilnice (se resetează la miezul nopții) și
/// realizări pe viață (cu praguri progresive).
class MissionDef {
  final String id;
  final String title;
  final String emoji;
  final String counterKey;
  final int target;
  final int rewardCoins;

  const MissionDef({
    required this.id,
    required this.title,
    required this.emoji,
    required this.counterKey,
    required this.target,
    required this.rewardCoins,
  });
}

const dailyMissions = [
  MissionDef(
    id: 'd_catch3',
    title: 'Prinde 3 Pokémoni',
    emoji: '⚪',
    counterKey: 'catches',
    target: 3,
    rewardCoins: 40,
  ),
  MissionDef(
    id: 'd_wp3',
    title: 'Vizitează 3 Waypoints',
    emoji: '💠',
    counterKey: 'waypoints',
    target: 3,
    rewardCoins: 30,
  ),
  MissionDef(
    id: 'd_arena1',
    title: 'Câștigă o luptă în Arenă',
    emoji: '🏆',
    counterKey: 'arenaWins',
    target: 1,
    rewardCoins: 50,
  ),
  MissionDef(
    id: 'd_feed3',
    title: 'Hrănește creaturile de 3 ori',
    emoji: '🍓',
    counterKey: 'feeds',
    target: 3,
    rewardCoins: 25,
  ),
];

const achievements = [
  // Capturi
  MissionDef(id: 'a_catch5', title: 'Prinde 5 Pokémoni', emoji: '⚪', counterKey: 'catches', target: 5, rewardCoins: 50),
  MissionDef(id: 'a_catch25', title: 'Prinde 25 de Pokémoni', emoji: '⚪', counterKey: 'catches', target: 25, rewardCoins: 150),
  MissionDef(id: 'a_catch75', title: 'Prinde 75 de Pokémoni', emoji: '⚪', counterKey: 'catches', target: 75, rewardCoins: 400),
  // Evoluții
  MissionDef(id: 'a_evo1', title: 'Prima evoluție', emoji: '✨', counterKey: 'evolutions', target: 1, rewardCoins: 60),
  MissionDef(id: 'a_evo5', title: '5 evoluții', emoji: '✨', counterKey: 'evolutions', target: 5, rewardCoins: 200),
  MissionDef(id: 'a_evo15', title: '15 evoluții', emoji: '✨', counterKey: 'evolutions', target: 15, rewardCoins: 500),
  // Waypoints
  MissionDef(id: 'a_wp10', title: '10 Waypoints vizitate', emoji: '💠', counterKey: 'waypoints', target: 10, rewardCoins: 80),
  MissionDef(id: 'a_wp50', title: '50 de Waypoints vizitate', emoji: '💠', counterKey: 'waypoints', target: 50, rewardCoins: 300),
  // Arena
  MissionDef(id: 'a_arena5', title: '5 victorii în Arenă', emoji: '🏆', counterKey: 'arenaWins', target: 5, rewardCoins: 120),
  MissionDef(id: 'a_arena20', title: '20 de victorii în Arenă', emoji: '🏆', counterKey: 'arenaWins', target: 20, rewardCoins: 350),
  // Campanie
  MissionDef(id: 'a_camp5', title: 'Treci de nivelul 5 din Campanie', emoji: '🗺', counterKey: 'campaignCleared', target: 5, rewardCoins: 100),
  MissionDef(id: 'a_camp15', title: 'Treci de nivelul 15 din Campanie', emoji: '🗺', counterKey: 'campaignCleared', target: 15, rewardCoins: 250),
  MissionDef(id: 'a_camp30', title: 'Termină Campania', emoji: '👑', counterKey: 'campaignCleared', target: 30, rewardCoins: 1000),
  // Antrenor
  MissionDef(id: 'a_lvl5', title: 'Atinge nivelul 5 de antrenor', emoji: '⭐', counterKey: 'trainerLevel', target: 5, rewardCoins: 100),
  MissionDef(id: 'a_lvl10', title: 'Atinge nivelul 10 de antrenor', emoji: '⭐', counterKey: 'trainerLevel', target: 10, rewardCoins: 300),
];
