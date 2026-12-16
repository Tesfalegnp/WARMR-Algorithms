;; =============================================================================
;; tests/m5-isurp-normalization-test.metta
;; =============================================================================
;; Milestone 5 — ISurp Normalization TRUE & Abstractness Ranking Verification
;;
;; Verifies:
;;   1. NORMALIZATION TRUE on ugly-sodaDrinker (DB-SIZE 60) yields exact
;;      0.8333333333333334 (= 5/6) for 3-clause man & ugly & sodaDrinker.
;;   2. Abstractness ranking emits (most-abstract-block ...) and
;;      (most-abstract-block-support ...) selecting the higher-support 1-clause
;;      block for open/abstract variable tie-breaking.
;; =============================================================================

;; TEST-AUX src/surprisingness/isurp/partitions.metta
;; TEST-AUX src/surprisingness/isurp/block-support.metta
;; TEST-AUX src/surprisingness/isurp/abstractness.metta
;; TEST-AUX src/surprisingness/isurp/equality-probability.metta
;; TEST-AUX src/surprisingness/isurp/independence-estimation.metta
;; TEST-AUX src/surprisingness/isurp/empirical-probability.metta
;; TEST-AUX src/surprisingness/isurp/interval.metta
;; TEST-AUX src/surprisingness/isurp/isurp.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta

(INPUT DB db)
(INPUT DB-SIZE 60)
(INPUT NORMALIZATION TRUE)

(INPUT PATTERN
  ((, (Inheritance $x man)
      (Inheritance $x ugly)
      (Inheritance $x sodaDrinker))
   5))

(EXPECTED-RESULT three_normalized
  (isurp-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 0.8333333333333334))

;; For 2-block partition ({man, ugly}, {sodaDrinker}), block {sodaDrinker} (size 1, supp 10)
;; outranks {man, ugly} (size 2, supp 5) under size_priority = 5e12 - size*1e12.
(EXPECTED-RESULT abstract_best_blk
  (most-abstract-block
    ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker))
    (((Inheritance (var 0) man) (Inheritance (var 0) ugly)) ((Inheritance (var 0) sodaDrinker)))
    (var 0)
    ((Inheritance (var 0) sodaDrinker))))

(EXPECTED-RESULT abstract_best_sup
  (most-abstract-block-support
    ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker))
    (((Inheritance (var 0) man) (Inheritance (var 0) ugly)) ((Inheritance (var 0) sodaDrinker)))
    (var 0)
    ((Inheritance (var 0) sodaDrinker))
    10))
