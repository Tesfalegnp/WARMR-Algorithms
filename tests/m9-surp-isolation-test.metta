;; =============================================================================
;; tests/m9-surp-isolation-test.metta
;; =============================================================================
;; Milestone 9 — Single-Method Selection & Non-Interference Verification
;;
;; Verifies that selecting SURP_METHOD isurp evaluates and emits ONLY isurp
;; results, without silently mixing or publishing JSD / Surp_I / Surp_II
;; unified outputs.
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
(SURP_METHOD isurp)
(SURP_PATTERN ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 5)

(EXPECTED-RESULT iso_isurp_only
  (surprisingness-of isurp ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 1.9290123456790123e-5))

;; Ensure non-selected methods do NOT appear in unified output
;; TEST-ABSENT (surprisingness-of jsd ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) 0.8507324751176143)
;; TEST-ABSENT (surprisingness-of surprisingness-ii ((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker)) Null)
