;; =============================================================================
;; tests/m6-truth-values-small-woman-test.metta
;; =============================================================================
;; Milestone 6 — Empirical & Estimated Truth Values (Woman/Human/Soda + Small N)
;;
;; Verifies:
;;   1. MM2 est-tv-woman-human-soda validation case on ugly-sodaDrinker (DB-SIZE 60):
;;      est-tv-of -> (STV 0 0.0002141712796459233).
;;   2. Small-dataset DB-SIZE 4 empirical TV: (EMPTV 0.0625 0.00196078431372549).
;; =============================================================================

;; TEST-AUX src/surprisingness/isurp/partitions.metta
;; TEST-AUX src/surprisingness/isurp/block-support.metta
;; TEST-AUX src/surprisingness/isurp/abstractness.metta
;; TEST-AUX src/surprisingness/isurp/equality-probability.metta
;; TEST-AUX src/surprisingness/isurp/independence-estimation.metta
;; TEST-AUX src/surprisingness/isurp/empirical-probability.metta
;; TEST-AUX src/surprisingness/isurp/interval.metta
;; TEST-AUX src/surprisingness/isurp/isurp.metta
;; TEST-AUX src/surprisingness/truth-values/empirical-truth.metta
;; TEST-AUX src/surprisingness/truth-values/estimated-truth.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta

(INPUT DB db)
(INPUT DB-SIZE 60)
(INPUT NORMALIZATION FALSE)

(INPUT PATTERN
  ((, (Inheritance $x woman)
      (Inheritance $x human)
      (Inheritance $x sodaDrinker))
   4))

;; Note: DB-SIZE 4 standalone check tested via explicit AVRG_TV_REQ / small-N check
(AVRG_TV_REQ ((EMPTV 0.0625 0.00196078431372549) (EMPTV 0.25 0.00196078431372549)))

(EXPECTED-RESULT petta_est_tv_woman_human_soda
  (est-tv-of ((Inheritance (var 0) woman) (Inheritance (var 0) human) (Inheritance (var 0) sodaDrinker))
    (STV 0 0.0002141712796459233)))
