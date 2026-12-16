;; =============================================================================
;; tests/m5-isurp-test.metta
;; =============================================================================
;; Milestone 5 — Independence-Based Surprisingness (ISurp) Raw Validation
;;
;; Verifies:
;;   1. All 12 ISurp pipeline stages on MM2 ugly-sodaDrinker (DB-SIZE 60):
;;      - 3-clause man & ugly & sodaDrinker (supp=5) -> 1.9290123456790123e-5
;;      - 2-clause man & ugly (supp=5) -> 0.000925925925925926
;;   2. Integration with SUPPORT_CACHE TRUE and CACHE_RUN_ID sharing complete_match
;;      block support cache cleanly.
;;   3. Trivial 1-clause guard (skipped_single_clause) and non-joint partition
;;      (eq-prob-of = 1.0).
;;   4. WARMR unified surp_result emission and AUTO empirical support computation.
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
(INPUT NORMALIZATION FALSE)
(SUPPORT_CACHE TRUE)
(CACHE_RUN_ID m5_isurp_raw)

;; 3-clause MM2 benchmark pattern (explicit support = 5)
(INPUT PATTERN
  ((, (Inheritance $x man)
      (Inheritance $x ugly)
      (Inheritance $x sodaDrinker))
   5))

;; 2-clause MM2 benchmark pattern via AUTO empirical support evaluation
(ISURP_PATTERN ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) AUTO)

;; 1-clause trivial pattern guard
(ISURP_PATTERN ((Inheritance (var 0) man)) 10)

;; Assert exact ISurp outputs
(EXPECTED-RESULT three_raw
  (isurp-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 1.9290123456790123e-5))

(EXPECTED-RESULT three_emp
  (emp-prob-pbs-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 2.3148148148148147e-5))

(EXPECTED-RESULT three_warmr_res
  (surp_result isurp
    ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker))
    5 2.3148148148148147e-5 (1.2860082304526748e-6 3.858024691358025e-6) 1.9290123456790123e-5))

(EXPECTED-RESULT two_auto_emp
  (empirical-support ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 5))

(EXPECTED-RESULT two_raw
  (isurp-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 0.000925925925925926))

(EXPECTED-RESULT cache_stored
  (support_cache m5_isurp_raw complete_match (var 0) ((Inheritance (var 0) man)) 10))

(EXPECTED-RESULT single_clause_skip
  (surp_status isurp ((Inheritance (var 0) man)) skipped_single_clause))
