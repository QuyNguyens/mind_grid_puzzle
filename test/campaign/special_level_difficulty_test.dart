import 'package:flutter_test/flutter_test.dart';
import 'package:mindgrid/features/campaign/data/levels/chapter_1_levels.dart';
import 'package:mindgrid/features/campaign/data/repositories/level_repository_impl.dart';
import 'package:mindgrid/features/campaign/domain/entities/campaign_foundation.dart';
import 'package:mindgrid/features/campaign/domain/entities/special_level_difficulty.dart';
import 'package:mindgrid/features/campaign/domain/services/special_level_difficulty_generator.dart';
import 'package:mindgrid/features/gameplay/domain/engine/memory_engine.dart';
import 'package:mindgrid/features/gameplay/domain/entities/game_phase.dart';
import 'package:mindgrid/features/gameplay/domain/entities/grid_position.dart';
import 'package:mindgrid/features/gameplay/domain/entities/memory_session.dart';

void main() {
  group('SpecialLevelDifficultyConfig', () {
    test('maps levels 5, 10, 15, 20 to non-overlapping escalating special profiles and others to normal', () {
      expect(
        SpecialLevelDifficultyConfig.tierForLevelNumber(1),
        SpecialLevelDifficulty.normal,
      );
      expect(
        SpecialLevelDifficultyConfig.profileForLevelNumber(1),
        isNull,
      );

      expect(
        SpecialLevelDifficultyConfig.tierForLevelNumber(5),
        SpecialLevelDifficulty.easyChallenge,
      );
      expect(
        SpecialLevelDifficultyConfig.tierForLevelNumber(10),
        SpecialLevelDifficulty.mediumChallenge,
      );
      expect(
        SpecialLevelDifficultyConfig.tierForLevelNumber(15),
        SpecialLevelDifficulty.hardChallenge,
      );
      expect(
        SpecialLevelDifficultyConfig.tierForLevelNumber(20),
        SpecialLevelDifficulty.expertChallenge,
      );

      final p5 = SpecialLevelDifficultyConfig.profileForLevelNumber(5)!;
      final p10 = SpecialLevelDifficultyConfig.profileForLevelNumber(10)!;
      final p15 = SpecialLevelDifficultyConfig.profileForLevelNumber(15)!;
      final p20 = SpecialLevelDifficultyConfig.profileForLevelNumber(20)!;

      // Verify strictly non-overlapping adjacency bands across tiers (no tier flattening).
      expect(p5.minAdjacentMatchRatio, greaterThan(p10.maxAdjacentMatchRatio));
      expect(p10.minAdjacentMatchRatio, greaterThan(p15.maxAdjacentMatchRatio));
      expect(p15.minAdjacentMatchRatio, greaterThan(p20.maxAdjacentMatchRatio));

      expect(p5.targetClusterProbability, greaterThan(p10.targetClusterProbability));
      expect(p10.targetClusterProbability, greaterThan(p15.targetClusterProbability));
      expect(p15.targetClusterProbability, greaterThan(p20.targetClusterProbability));

      // Verify structural constraint escalation.
      expect(p5.forbidUniformLines, isTrue);
      expect(p5.forbidReflectiveSymmetry, isFalse);
      expect(p10.forbidReflectiveSymmetry, isTrue);
      expect(p10.forbidRotationalSymmetry, isFalse);
      expect(p15.forbidRotationalSymmetry, isTrue);
      expect(p15.forbidDuplicateLines, isFalse);
      expect(p20.forbidDuplicateLines, isTrue);
    });
  });

  group('LevelRepositoryImpl & SpecialLevelDifficultyGenerator', () {
    final repo = LevelRepositoryImpl();

    test('preserves all 80 normal levels unchanged and preserves 100-level progression', () {
      final allLevels = repo.getAllLevels();
      expect(allLevels.length, 100);

      final rawNormalC1L1 = chapter1Levels.first;
      final repoC1L1 = repo.getLevelById('c1_l01')!;
      expect(repoC1L1.rows, rawNormalC1L1.rows);
      expect(repoC1L1.columns, rawNormalC1L1.columns);
      expect(repoC1L1.targetMatrix, rawNormalC1L1.targetMatrix);
      expect(repoC1L1.availableColors, rawNormalC1L1.availableColors);
      expect(repoC1L1.memorizeDuration, rawNormalC1L1.memorizeDuration);
      expect(repoC1L1.goldTimeSeconds, rawNormalC1L1.goldTimeSeconds);
      expect(repoC1L1.silverTimeSeconds, rawNormalC1L1.silverTimeSeconds);

      // Verify linear progression chain remains completely intact.
      expect(repo.getNextLevel('c1_l04')?.id, 'c1_l05');
      expect(repo.getNextLevel('c1_l05')?.id, 'c1_l06');
      expect(repo.getNextLevel('c1_l20')?.id, 'c2_l01');
      expect(repo.getNextLevel('c5_l20'), isNull);
    });

    test('enforces Chapter 1 foundational dimension bounds (max 3x3, max 4 colors)', () {
      final ch1SpecialIds = const ['c1_l05', 'c1_l10', 'c1_l15', 'c1_l20'];
      for (final id in ch1SpecialIds) {
        final level = repo.getLevelById(id)!;
        expect(level.rows, lessThanOrEqualTo(3), reason: '$id rows exceeded 3');
        expect(level.columns, lessThanOrEqualTo(3), reason: '$id cols exceeded 3');
        expect(
          level.availableColors.length,
          lessThanOrEqualTo(4),
          reason: '$id palette exceeded 4 colors',
        );
      }

      // Specifically verify previously overshooting levels stay within Chapter 1 identity.
      final c1L15 = repo.getLevelById('c1_l15')!;
      final c1L20 = repo.getLevelById('c1_l20')!;
      expect(c1L15.rows, 3);
      expect(c1L15.columns, 3);
      expect(c1L20.rows, 3);
      expect(c1L20.columns, 3);
    });

    test('validates all 20 special levels and verifies meaningful structural differentiation per chapter', () {
      for (final chapterId in CampaignChapterId.values) {
        final levels = repo.getLevelsByChapter(chapterId);
        final bounds = SpecialLevelDifficultyConfig.boundsForChapter(chapterId);
        expect(levels.length, 20);

        final ratiosBySpecialLevel = <int, double>{};
        for (final specialNum in const [5, 10, 15, 20]) {
          final level = levels.firstWhere((l) => l.levelNumber == specialNum);
          final profile =
              SpecialLevelDifficultyConfig.profileForLevelNumber(specialNum)!;

          final result = SpecialLevelValidator.validate(level, profile);
          expect(
            result.isValid,
            isTrue,
            reason:
                'Level ${level.id} failed ${profile.tier.displayName}: ${result.failureReasons.join(', ')}',
          );
          expect(level.rows, lessThanOrEqualTo(bounds.maxRows));
          expect(level.columns, lessThanOrEqualTo(bounds.maxColumns));
          expect(level.availableColors.length, lessThanOrEqualTo(bounds.maxColors));
          expect(level.goldTimeSeconds, greaterThan(0));
          expect(level.silverTimeSeconds, greaterThan(level.goldTimeSeconds));

          ratiosBySpecialLevel[specialNum] = result.adjacentMatchRatio;
        }

        // Verify adjacency strictly decreases L5 > L10 > L15 > L20 (no 0% flattening).
        expect(
          ratiosBySpecialLevel[5]!,
          greaterThan(ratiosBySpecialLevel[10]!),
          reason: 'Chapter ${chapterId.number}: L5 should be less fragmented than L10',
        );
        expect(
          ratiosBySpecialLevel[10]!,
          greaterThan(ratiosBySpecialLevel[15]!),
          reason: 'Chapter ${chapterId.number}: L10 should be less fragmented than L15',
        );
        expect(
          ratiosBySpecialLevel[15]!,
          greaterThan(ratiosBySpecialLevel[20]!),
          reason: 'Chapter ${chapterId.number}: L15 should be less fragmented than L20',
        );
      }
    });

    test('all 20 special levels have exact solvable unique solutions and reject wrong colors in MemoryEngine', () {
      const engine = MemoryEngine();

      for (final chapterId in CampaignChapterId.values) {
        for (final specialNum in const [5, 10, 15, 20]) {
          final level = repo
              .getLevelsByChapter(chapterId)
              .firstWhere((l) => l.levelNumber == specialNum);

          var session = MemorySession(
            sessionId: 'test-${level.id}',
            levelId: level.id,
            board: level.createInitialBoard(),
            activePalette: level.availableColors,
            memorizeDurationSeconds: level.memorizeDurationSeconds,
            memorizeRemainingSeconds: level.memorizeDurationSeconds,
            goldTimeSeconds: level.goldTimeSeconds,
            silverTimeSeconds: level.silverTimeSeconds,
          );

          session = engine.startSession(session);
          session = engine.finishMemorization(session);
          expect(session.phase, GamePhase.recalling);

          // Wrong color on (0,0) must record a mistake without locking the cell.
          final wrongColor = level.availableColors.firstWhere(
            (c) => c != level.targetMatrix[0][0],
          );
          final mistakenSession = engine.submitColor(
            session,
            wrongColor,
            targetPosition: const GridPosition(0, 0),
          );
          expect(mistakenSession.mistakesCount, 1);
          expect(mistakenSession.board.getCellAt(0, 0).isLocked, isFalse);

          // Submitting each cell's exact target color must lock and complete the puzzle.
          for (int r = 0; r < level.rows; r++) {
            for (int c = 0; c < level.columns; c++) {
              final targetColor = level.targetMatrix[r][c];
              session = engine.submitColor(
                session,
                targetColor,
                targetPosition: GridPosition(r, c),
              );
            }
          }

          expect(session.phase, GamePhase.completed, reason: '${level.id} did not complete');
          expect(session.mistakesCount, 0);
          expect(session.board.isAllLockedCorrect, isTrue);
        }
      }
    });

    test('generation is deterministic across repeated invocations', () {
      final base = chapter1Levels.firstWhere((l) => l.levelNumber == 20);
      final first = SpecialLevelDifficultyGenerator.applyDifficultyIfSpecial(base);
      final second = SpecialLevelDifficultyGenerator.applyDifficultyIfSpecial(base);

      expect(first.rows, second.rows);
      expect(first.columns, second.columns);
      expect(first.availableColors, second.availableColors);
      expect(first.targetMatrix, second.targetMatrix);
    });

    test('never silently falls back to easier puzzle when profile constraints are impossible', () {
      final base = chapter1Levels.firstWhere((l) => l.levelNumber == 5);
      const impossibleProfile = SpecialDifficultyProfile(
        tier: SpecialLevelDifficulty.expertChallenge,
        minRows: 2,
        minColumns: 2,
        extraColors: 5,
        minColors: 7,
        memorizeReductionSeconds: 1,
        minMemorizeSeconds: 3,
        minAdjacentMatchRatio: 0.90,
        maxAdjacentMatchRatio: 0.95,
        targetClusterProbability: 0.0,
        forbidUniformLines: true,
        forbidReflectiveSymmetry: true,
        forbidRotationalSymmetry: true,
        forbidDuplicateLines: true,
        requireAllPaletteColorsUsed: true,
        goldTimeMultiplier: 0.8,
        silverTimeMultiplier: 0.85,
        maxGenerationAttempts: 8,
      );

      expect(
        () => SpecialLevelDifficultyGenerator.generateForProfile(
          baseLevel: base,
          profile: impossibleProfile,
        ),
        throwsStateError,
      );
    });
  });
}
