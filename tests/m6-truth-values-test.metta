;; =============================================================================
;; tests/m6-truth-values-test.metta
;; =============================================================================
;; Milestone 6 — Empirical & Estimated Truth Values (MM2 Corpus Parity)
;;
;; Verifies:
;;   1. Empirical truth values (EMPTV strength confidence) across DB-SIZE 60
;;      (3-clause ugly&man&sodaDrinker -> 2.3148148148148147e-5 / 0.09963099630996311;
;;       2-clause ugly&man -> 0.001388888888888889 / 0.08181818181818183)
;;      and zero-support handling (EMPTV 0.0 ...).
;;   2. Beta(alpha, beta) moments (TV_BETA_REQ), mk_stv normal + degenerate edge
;;      branches (alpha<=1 -> 0, beta<=1 -> 1, zero variance guard).
;;   3. Full est-tv pipeline on ugly-sodaDrinker (DB-SIZE 60):
;;      est-tv-of -> (STV 0 0.00027229280235977334).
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

;; 1. 3-clause ugly & man & sodaDrinker (for emp-tv & full est-tv pipeline)
(INPUT PATTERN
  ((, (Inheritance $x ugly)
      (Inheritance $x man)
      (Inheritance $x sodaDrinker))
   5))

;; 2. 2-clause ugly & man emp-tv only (via EMP_TV_PATTERN so est-tv partition doesn't mix extra tests unless wanted)
(EMP_TV_PATTERN ((Inheritance (var 0) ugly) (Inheritance (var 0) man)) 5)

;; 3. Zero-support pattern empirical TV
(EMP_TV_PATTERN ((Inheritance (var 0) man) (Inheritance (var 0) woman)) 0)

;; 4. Standalone Beta & mk_stv edge-case checks
(TV_BETA_REQ (EMPTV 0.5 0.5))
(MK_STV_REQ 0.5 0.01)
(MK_STV_REQ 0.5 0.0)

;; Assertions: empirical TVs
(EXPECTED-RESULT emp_tv_three
  (emp-tv-of ((Inheritance (var 0) ugly) (Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker))
    (EMPTV 2.3148148148148147e-5 0.09963099630996311)))

(EXPECTED-RESULT emp_tv_two
  (emp-tv-of ((Inheritance (var 0) ugly) (Inheritance (var 0) man))
    (EMPTV 0.001388888888888889 0.08181818181818183)))

(EXPECTED-RESULT emp_tv_zero
  (emp-tv-of ((Inheritance (var 0) man) (Inheritance (var 0) woman))
    (EMPTV 0.0 0.08181818181818183)))

;; Assertions: standalone Beta (c=0.5 -> count=800, alpha=401, beta=401 -> mean=0.5) & zero-variance guard
(EXPECTED-RESULT beta_mean_half
  (tv-beta-mean (EMPTV 0.5 0.5) 0.5))

(EXPECTED-RESULT mk_stv_normal
  (mk-stv-of 0.5 0.01 (STV 0.5 0.0267639902676399)))

(EXPECTED-RESULT mk_stv_zero_var
  (mk-stv-of 0.5 0.0 (STV 0.5 0.9999998)))

;; Assertion: exact MM2 est-tv pipeline match
(EXPECTED-RESULT est_tv_ugly_man_soda
  (est-tv-of ((Inheritance (var 0) ugly) (Inheritance (var 0) man) (Inheritance (var 0) sodaDrinker))
    (STV 0 0.00027229280235977334)))
