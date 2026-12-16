;; =============================================================================
;; tests/m6-emp-small-db-test.metta
;; =============================================================================
;; Milestone 6 — Small-N Empirical TV, Zero-Universe Guard & Beta Mode Edge Cases
;;
;; Verifies:
;;   1. DB-SIZE 4 empirical TV matches MM2 emp-tv-test exact values:
;;      (EMPTV 0.0625 0.00196078431372549).
;;   2. Confidence increases monotonically from small DB (N=4, conf~0.00196) to
;;      larger DB (tested in m6-truth-values-test, N=60 -> ~0.0818 / ~0.0996).
;;   3. Degenerate Beta mode branches in mk_stv:
;;      - alpha > 1, beta <= 1 -> strength = 1
;;      - alpha <= 1, beta <= 1 -> strength = mean
;; =============================================================================

;; TEST-AUX src/surprisingness/truth-values/empirical-truth.metta
;; TEST-AUX src/surprisingness/truth-values/estimated-truth.metta

(INPUT DB-SIZE 4)

(INPUT PATTERN
  ((, (Inheritance $x man)
      (Inheritance $x ugly))
   1))

;; alpha = 8.075 > 1, beta = 0.425 <= 1 -> edge_beta -> (STV 1 conf)
(MK_STV_REQ 0.95 0.005)
;; alpha = 0.0125 <= 1, beta = 0.1125 <= 1 -> edge_both -> (STV 0.1 conf)
(MK_STV_REQ 0.1 0.08)

(EXPECTED-RESULT small_db_emp_tv
  (emp-tv-of ((Inheritance (var 0) man) (Inheritance (var 0) ugly))
    (EMPTV 0.0625 0.00196078431372549)))

(EXPECTED-RESULT mk_stv_edge_beta
  (mk-stv-of 0.95 0.005 (STV 1 0.00805951642901427)))

(EXPECTED-RESULT mk_stv_edge_both
  (mk-stv-of 0.1 0.08 (STV 0.1 0.0001249843769528809)))
