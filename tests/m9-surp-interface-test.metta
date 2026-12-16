;; =============================================================================
;; tests/m9-surp-interface-test.metta
;; =============================================================================
;; Milestone 9 — Unified Surprisingness Dispatcher Verification
;;
;; Verifies:
;;   1. SURP_METHOD all evaluates isurp, jsd, surprisingness-i, and
;;      surprisingness-ii independently without silent score combining.
;;   2. Each unified_surp_result preserves method, pattern, support, expected,
;;      actual, score, config, and status.
;;   3. SURP_METHOD isolation check (tested cleanly across separate cases and
;;      verified with SURP_METHOD isurp vs none in companion checks).
;; =============================================================================

;; TEST-AUX src/surprisingness/surp.metta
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
;; TEST-AUX src/surprisingness/jsd/distributions.metta
;; TEST-AUX src/surprisingness/jsd/divergence.metta
;; TEST-AUX src/surprisingness/jsd/distance.metta
;; TEST-AUX src/surprisingness/surp-i.metta
;; TEST-AUX src/surprisingness/surp-ii.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta

(INPUT DB db)
(INPUT DB-SIZE 60)
(INPUT NORMALIZATION FALSE)
(SURP_METHOD all)
(SURP_DENOM 20)

;; Frequent patterns feeding both SURP_I (via SURP_DENOM 20 -> key-prevalence probs) & all methods
(CONJ_SURP_AUTO TRUE)
(conj_frequent_pattern 1 ((Inheritance (var 0) man)) 10)
(conj_frequent_pattern 1 ((Inheritance (var 0) ugly)) 10)
(conj_frequent_pattern 1 ((Inheritance (var 0) sodaDrinker)) 10)
(conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) ugly)) 5)
(conj_frequent_pattern 3 ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5)

;; Explicit subpatterns & Type-2 superpattern for Surp_I / Surp_II completeness
(conj_frequent_pattern 2 ((Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker)) 5)
(conj_frequent_pattern 2 ((Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5)

;; Verify all 4 methods emit separate unified_surp_result provenance records for the 3-clause pattern:
(EXPECTED-RESULT m9_isurp_score
  (surprisingness-of isurp ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 1.9290123456790123e-5))

(EXPECTED-RESULT m9_isurp_unified
  (unified_surp_result
    (method isurp)
    (pattern ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)))
    (support 5)
    (expected (1.2860082304526748e-6 3.858024691358025e-6))
    (actual 2.3148148148148147e-5)
    (score 1.9290123456790123e-5)
    (config (db_size 60) (norm FALSE))
    (status ok)))

(EXPECTED-RESULT m9_jsd_score
  (surprisingness-of jsd ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 0.8507324751176143))

(EXPECTED-RESULT m9_jsd_unified
  (unified_surp_result
    (method jsd)
    (pattern ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)))
    (support 5)
    (expected (STV 0 0.00027229280235977334))
    (actual (EMPTV 2.3148148148148147e-5 0.09963099630996311))
    (score 0.8507324751176143)
    (config (db_size 60) (jsd_bins 10) (divergence 0.7237457442197422))
    (status ok)))

;; Surp_I on man & ugly & sodaDrinker with P_key = supp/20:
;; P(single) = 0.5, P(pair) = 0.25, P(triple) = 0.25; E({AB,C}) = 0.25*0.5 = 0.125 -> |0.25-0.125|/0.125 = 1.0!
(EXPECTED-RESULT m9_surp_i_score
  (surprisingness-of surprisingness-i ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 1.0))

(EXPECTED-RESULT m9_surp_i_unified
  (unified_surp_result
    (method surprisingness-i)
    (pattern ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)))
    (support 0.25)
    (expected 0.125)
    (actual 0.25)
    (score 1.0)
    (config (prob_denom 20))
    (status ok)))

;; Surp_II with no Type-2 superpattern returns Null + status no_type2_superpattern
(EXPECTED-RESULT m9_surp_ii_null
  (surprisingness-of surprisingness-ii ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) Null))

(EXPECTED-RESULT m9_surp_ii_unified
  (unified_surp_result
    (method surprisingness-ii)
    (pattern ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)))
    (support 0.25)
    (expected Null)
    (actual 0.25)
    (score Null)
    (config (superpattern_type type2))
    (status no_type2_superpattern)))

;; Single-clause status preserved
(EXPECTED-RESULT m9_single_skip
  (unified_surp_result
    (method isurp)
    (pattern ((Inheritance (var 0) man)))
    (support 10)
    (expected na)
    (actual na)
    (score na)
    (config (db_size 60) (norm FALSE))
    (status skipped_single_clause)))
