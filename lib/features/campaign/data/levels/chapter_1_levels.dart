import '../../domain/entities/campaign_foundation.dart';
import '../../domain/entities/puzzle_level.dart';
import '../../../gameplay/domain/entities/grid_color.dart';

/// Handcrafted levels for Chapter 1 (Levels 1 to 20).
/// Immutable list of calibrated puzzle levels.
final List<PuzzleLevel> chapter1Levels = List.unmodifiable([
  // Level 1: First Diagonal (2x2, 2 colors)
  PuzzleLevel(
    id: 'c1_l01',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 1,
    rows: 2,
    columns: 2,
    memorizeDuration: const Duration(seconds: 7),
    goldTimeSeconds: 12,
    silverTimeSeconds: 18,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.crimsonRed,
    },
    targetMatrix: const [
      [GridColor.crimsonRed, GridColor.cobaltBlue],
      [GridColor.cobaltBlue, GridColor.crimsonRed],
    ],
  ),
  // Level 2: Horizon (2x2, 2 colors)
  PuzzleLevel(
    id: 'c1_l02',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 2,
    rows: 2,
    columns: 2,
    memorizeDuration: const Duration(seconds: 7),
    goldTimeSeconds: 12,
    silverTimeSeconds: 18,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.emeraldGreen,
    },
    targetMatrix: const [
      [GridColor.cobaltBlue, GridColor.cobaltBlue],
      [GridColor.emeraldGreen, GridColor.emeraldGreen],
    ],
  ),
  // Level 3: Twin Pillars (2x2, 2 colors)
  PuzzleLevel(
    id: 'c1_l03',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 3,
    rows: 2,
    columns: 2,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 11,
    silverTimeSeconds: 16,
    availableColors: const {
      GridColor.crimsonRed,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.crimsonRed, GridColor.amberYellow],
      [GridColor.crimsonRed, GridColor.amberYellow],
    ],
  ),
  // Level 4: Dual Checker (2x2, 2 colors)
  PuzzleLevel(
    id: 'c1_l04',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 4,
    rows: 2,
    columns: 2,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 11,
    silverTimeSeconds: 16,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.emeraldGreen,
    },
    targetMatrix: const [
      [GridColor.emeraldGreen, GridColor.cobaltBlue],
      [GridColor.cobaltBlue, GridColor.emeraldGreen],
    ],
  ),
  // Level 5: Corner Accent (2x2, 2 colors)
  PuzzleLevel(
    id: 'c1_l05',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 5,
    rows: 2,
    columns: 2,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 11,
    silverTimeSeconds: 16,
    availableColors: const {
      GridColor.crimsonRed,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.amberYellow, GridColor.amberYellow],
      [GridColor.amberYellow, GridColor.crimsonRed],
    ],
  ),
  // Level 6: Alternating Waves (2x3, 2 colors)
  PuzzleLevel(
    id: 'c1_l06',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 6,
    rows: 2,
    columns: 3,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 13,
    silverTimeSeconds: 20,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.cobaltBlue, GridColor.amberYellow, GridColor.cobaltBlue],
      [GridColor.amberYellow, GridColor.cobaltBlue, GridColor.amberYellow],
    ],
  ),
  // Level 7: Vertical Wrap (3x2, 2 colors)
  PuzzleLevel(
    id: 'c1_l07',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 7,
    rows: 3,
    columns: 2,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 13,
    silverTimeSeconds: 20,
    availableColors: const {
      GridColor.emeraldGreen,
      GridColor.crimsonRed,
    },
    targetMatrix: const [
      [GridColor.crimsonRed, GridColor.emeraldGreen],
      [GridColor.crimsonRed, GridColor.crimsonRed],
      [GridColor.emeraldGreen, GridColor.crimsonRed],
    ],
  ),
  // Level 8: Tricolor Spectrum (2x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l08',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 8,
    rows: 2,
    columns: 3,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 14,
    silverTimeSeconds: 20,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.emeraldGreen,
      GridColor.crimsonRed,
    },
    targetMatrix: const [
      [GridColor.crimsonRed, GridColor.cobaltBlue, GridColor.emeraldGreen],
      [GridColor.crimsonRed, GridColor.cobaltBlue, GridColor.emeraldGreen],
    ],
  ),
  // Level 9: Stepping Stones (3x2, 3 colors)
  PuzzleLevel(
    id: 'c1_l09',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 9,
    rows: 3,
    columns: 2,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 14,
    silverTimeSeconds: 20,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.cyanGlow,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.cobaltBlue, GridColor.amberYellow],
      [GridColor.amberYellow, GridColor.cyanGlow],
      [GridColor.cyanGlow, GridColor.cobaltBlue],
    ],
  ),
  // Level 10: Symmetric Spine (2x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l10',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 10,
    rows: 2,
    columns: 3,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 11,
    silverTimeSeconds: 22,
    availableColors: const {
      GridColor.emeraldGreen,
      GridColor.neonOrange,
      GridColor.amethystPurple,
    },
    targetMatrix: const [
      [GridColor.amethystPurple, GridColor.neonOrange, GridColor.amethystPurple],
      [GridColor.emeraldGreen, GridColor.neonOrange, GridColor.emeraldGreen],
    ],
  ),
  // Level 11: Solar Cross (3x3, 2 colors)
  PuzzleLevel(
    id: 'c1_l11',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 11,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 16,
    silverTimeSeconds: 26,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.amberYellow, GridColor.cobaltBlue, GridColor.amberYellow],
      [GridColor.cobaltBlue, GridColor.cobaltBlue, GridColor.cobaltBlue],
      [GridColor.amberYellow, GridColor.cobaltBlue, GridColor.amberYellow],
    ],
  ),
  // Level 12: Cyan Nucleus (3x3, 2 colors)
  PuzzleLevel(
    id: 'c1_l12',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 12,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 16,
    silverTimeSeconds: 26,
    availableColors: const {
      GridColor.cyanGlow,
      GridColor.crimsonRed,
    },
    targetMatrix: const [
      [GridColor.crimsonRed, GridColor.crimsonRed, GridColor.crimsonRed],
      [GridColor.crimsonRed, GridColor.cyanGlow, GridColor.crimsonRed],
      [GridColor.crimsonRed, GridColor.crimsonRed, GridColor.crimsonRed],
    ],
  ),
  // Level 13: Layered Strata (3x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l13',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 13,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 13,
    silverTimeSeconds: 26,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.emeraldGreen,
      GridColor.crimsonRed,
    },
    targetMatrix: const [
      [GridColor.crimsonRed, GridColor.crimsonRed, GridColor.crimsonRed],
      [GridColor.cobaltBlue, GridColor.cobaltBlue, GridColor.cobaltBlue],
      [GridColor.emeraldGreen, GridColor.emeraldGreen, GridColor.emeraldGreen],
    ],
  ),
  // Level 14: Upright Trisection (3x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l14',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 14,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 6),
    goldTimeSeconds: 13,
    silverTimeSeconds: 26,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.crimsonRed,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.amberYellow, GridColor.cobaltBlue, GridColor.crimsonRed],
      [GridColor.amberYellow, GridColor.cobaltBlue, GridColor.crimsonRed],
      [GridColor.amberYellow, GridColor.cobaltBlue, GridColor.crimsonRed],
    ],
  ),
  // Level 15: Diagonal Shift (3x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l15',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 15,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 5),
    goldTimeSeconds: 14,
    silverTimeSeconds: 28,
    availableColors: const {
      GridColor.cyanGlow,
      GridColor.emeraldGreen,
      GridColor.amethystPurple,
    },
    targetMatrix: const [
      [GridColor.emeraldGreen, GridColor.amethystPurple, GridColor.cyanGlow],
      [GridColor.amethystPurple, GridColor.cyanGlow, GridColor.emeraldGreen],
      [GridColor.cyanGlow, GridColor.emeraldGreen, GridColor.amethystPurple],
    ],
  ),
  // Level 16: Thermal Star (3x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l16',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 16,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 5),
    goldTimeSeconds: 14,
    silverTimeSeconds: 28,
    availableColors: const {
      GridColor.neonOrange,
      GridColor.crimsonRed,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.crimsonRed, GridColor.amberYellow, GridColor.crimsonRed],
      [GridColor.amberYellow, GridColor.neonOrange, GridColor.amberYellow],
      [GridColor.crimsonRed, GridColor.amberYellow, GridColor.crimsonRed],
    ],
  ),
  // Level 17: Gemstone Halo (3x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l17',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 17,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 5),
    goldTimeSeconds: 15,
    silverTimeSeconds: 30,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.cyanGlow,
      GridColor.amethystPurple,
    },
    targetMatrix: const [
      [GridColor.cobaltBlue, GridColor.cyanGlow, GridColor.cobaltBlue],
      [GridColor.cyanGlow, GridColor.amethystPurple, GridColor.cyanGlow],
      [GridColor.cobaltBlue, GridColor.cyanGlow, GridColor.cobaltBlue],
    ],
  ),
  // Level 18: Emerald Spiral (3x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l18',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 18,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 5),
    goldTimeSeconds: 15,
    silverTimeSeconds: 30,
    availableColors: const {
      GridColor.cobaltBlue,
      GridColor.emeraldGreen,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.emeraldGreen, GridColor.emeraldGreen, GridColor.amberYellow],
      [GridColor.cobaltBlue, GridColor.amberYellow, GridColor.amberYellow],
      [GridColor.cobaltBlue, GridColor.cobaltBlue, GridColor.emeraldGreen],
    ],
  ),
  // Level 19: Color Cascade (3x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l19',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 19,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 5),
    goldTimeSeconds: 16,
    silverTimeSeconds: 32,
    availableColors: const {
      GridColor.emeraldGreen,
      GridColor.neonOrange,
      GridColor.crimsonRed,
    },
    targetMatrix: const [
      [GridColor.crimsonRed, GridColor.crimsonRed, GridColor.emeraldGreen],
      [GridColor.crimsonRed, GridColor.neonOrange, GridColor.emeraldGreen],
      [GridColor.neonOrange, GridColor.neonOrange, GridColor.emeraldGreen],
    ],
  ),
  // Level 20: Amethyst Diamond (3x3, 3 colors)
  PuzzleLevel(
    id: 'c1_l20',
    chapterId: CampaignChapterId.chapter1,
    levelNumber: 20,
    rows: 3,
    columns: 3,
    memorizeDuration: const Duration(seconds: 5),
    goldTimeSeconds: 16,
    silverTimeSeconds: 32,
    availableColors: const {
      GridColor.cyanGlow,
      GridColor.amethystPurple,
      GridColor.amberYellow,
    },
    targetMatrix: const [
      [GridColor.cyanGlow, GridColor.amethystPurple, GridColor.cyanGlow],
      [GridColor.amethystPurple, GridColor.amberYellow, GridColor.amethystPurple],
      [GridColor.cyanGlow, GridColor.amethystPurple, GridColor.cyanGlow],
    ],
  ),
]);
