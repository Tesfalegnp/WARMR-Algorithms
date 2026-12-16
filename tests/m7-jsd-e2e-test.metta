;; =============================================================================
;; tests/m7-jsd-e2e-test.metta
;; =============================================================================
;; Milestone 7 — Full End-to-End Truth-Value -> JSD Pipeline Integration
;;
;; Verifies:
;;   1. Complete pipeline: partitions -> block-support -> eq-prob -> emp-tv &
;;      est-tv -> Beta CDF -> midpoint CDF -> KLD -> JSD divergence & distance.
;;   2. Produces both jsd-divergence-pattern-of and jsd-surp-of alongside
;;      surp_result jsd record on ugly-sodaDrinker (DB-SIZE 60).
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
;; TEST-AUX src/surprisingness/jsd/distributions.metta
;; TEST-AUX src/surprisingness/jsd/divergence.metta
;; TEST-AUX src/surprisingness/jsd/distance.metta
;; TEST-AUX benchmarks/ugly-sodaDrinker.metta

(INPUT DB db)
(INPUT DB-SIZE 60)
(INPUT NORMALIZATION FALSE)

(INPUT PATTERN
  ((, (Inheritance $x ugly)
      (Inheritance $x man)
      (Inheritance $x sodaDrinker))
   5))

(EXPECTED-RESULT e2e_emp_tv
  (emp-tv-of ((Inheritance (var 0) ugly) (Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker))
    (EMPTV 2.3148148148148147e-5 0.09963099630996311)))

(EXPECTED-RESULT e2e_est_tv
  (est-tv-of ((Inheritance (var 0) ugly) (Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker))
    (STV 0 0.00027229280235977334)))

(EXPECTED-RESULT e2e_jsd_div
  (jsd-divergence-pattern-of ((Inheritance (var 0) ugly) (Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker)) 0.7237457442197422))

(EXPECTED-RESULT e2e_jsd_dist
  (jsd-surp-of ((Inheritance (var 0) ugly) (Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker)) 0.8507324751176143))

(EXPECTED-RESULT e2e_jsd_warmr_res
  (surp_result jsd
    ((Inheritance (var 0) ugly) (Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker))
    5
    (EMPTV 2.3148148148148147e-5 0.09963099630996311)
    (STV 0 0.00027229280235977334)
    (0.7237457442197422 0.8507324751176143)))
