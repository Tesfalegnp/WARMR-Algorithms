;; =============================================================================
;; tests/m7-jsd-test.metta
;; =============================================================================
;; Milestone 7 — Jensen-Shannon Divergence & Distance Verification (MM2 Parity)
;;
;; Verifies:
;;   1. Beta CDF sampling (`beta_cdf_f64`) matches MM2 beta-cdf-test.
;;   2. Midpoint CDF averaging + size-mismatch detection.
;;   3. KLD identical-distribution zero + size-mismatch detection.
;;   4. Do-JSD identity, divergence vs distance (dist = sqrt(div)), symmetry,
;;      and exact parity with MM2 (0.9994540468031129 on (STV 0.3 0.1) vs (0.7 0.1)).
;;   5. Small-sample low-confidence vs large-sample high-confidence behavior.
;; =============================================================================

;; TEST-AUX src/surprisingness/jsd/distributions.metta
;; TEST-AUX src/surprisingness/jsd/divergence.metta
;; TEST-AUX src/surprisingness/jsd/distance.metta

;; 1. Direct Beta CDF request
(jsd-cdf-request (STV 0.5 0.1) 2)

;; 2. Direct Average CDF + mismatch
(jsd-average-cdf-request (0.2 0.6 1.0) (0.4 0.7 1.0))
(jsd-average-cdf-request (0.2 1.0) (0.4 0.7 1.0))

;; 3. Direct KLD + mismatch
(jsd-kld-request (0.5 1.0) (0.5 1.0))
(jsd-kld-request (0.5 1.0) (0.25 0.75 1.0))

;; 4. JSD identical, non-identical, symmetric, and sample-size comparison
(do-jsd-request (STV 0.5 0.1) (STV 0.5 0.1) 4)
(do-jsd-request (STV 0.3 0.1) (STV 0.7 0.1) 4)
(do-jsd-request (STV 0.7 0.1) (STV 0.3 0.1) 4)

;; Identical pattern TV check
(emp-tv-of pattern-a (EMPTV 0.5 0.1))
(est-tv-of pattern-a (STV 0.5 0.1))

;; Small confidence vs large confidence JSD contrast
(do-jsd-request (EMPTV 0.6 0.01) (STV 0.4 0.01) 10)
(do-jsd-request (EMPTV 0.6 0.9) (STV 0.4 0.9) 10)

;; Assertions
(EXPECTED-RESULT beta_cdf_mid_end
  (jsd-cdf-of (STV 0.5 0.1) 2 (0.5000000000000238 1.0)))

(EXPECTED-RESULT average_cdf
  (jsd-average-cdf-of (0.2 0.6 1.0) (0.4 0.7 1.0) (0.30000000000000004 0.6499999999999999 1.0)))

(EXPECTED-RESULT average_cdf_mismatch
  (jsd-average-cdf-size-mismatch (0.2 1.0) (0.4 0.7 1.0)))

(EXPECTED-RESULT identical_cdf_kld
  (jsd-kld-of (0.5 1.0) (0.5 1.0) 0.0))

(EXPECTED-RESULT kld_mismatch
  (jsd-kld-size-mismatch (0.5 1.0) (0.25 0.75 1.0)))

(EXPECTED-RESULT identical_tv_dist
  (do-jsd-of (STV 0.5 0.1) (STV 0.5 0.1) 4 0.0))

(EXPECTED-RESULT identical_tv_div
  (jsd-divergence-of (STV 0.5 0.1) (STV 0.5 0.1) 4 0.0))

(EXPECTED-RESULT nonidentical_tv_dist
  (do-jsd-of (STV 0.3 0.1) (STV 0.7 0.1) 4 0.9994540468031129))

(EXPECTED-RESULT symmetric_tv_dist
  (do-jsd-of (STV 0.7 0.1) (STV 0.3 0.1) 4 0.9994540468031129))

(EXPECTED-RESULT identical_pattern_jsd
  (jsd-surp-of pattern-a 0.0))

(EXPECTED-RESULT small_conf_div
  (jsd-divergence-of (EMPTV 0.6 0.01) (STV 0.4 0.01) 10 0.17593876126387129))

(EXPECTED-RESULT small_conf_dist
  (jsd-distance-of (EMPTV 0.6 0.01) (STV 0.4 0.01) 10 0.41945054686324024))

(EXPECTED-RESULT large_conf_div
  (jsd-divergence-of (EMPTV 0.6 0.9) (STV 0.4 0.9) 10 1.0))

(EXPECTED-RESULT large_conf_dist
  (jsd-distance-of (EMPTV 0.6 0.9) (STV 0.4 0.9) 10 1.0))
