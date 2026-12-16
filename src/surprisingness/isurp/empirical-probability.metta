;; =============================================================================
;; src/surprisingness/isurp/empirical-probability.metta
;; =============================================================================
;; Purpose:
;;   Computes exact direct empirical probability:
;;     universe_count(pattern) = DB-SIZE ^ |pattern|
;;     emp_prob(pattern)       = support(pattern) / universe_count(pattern)
;;
;; Inputs:
;;   (INPUT DB-SIZE $db_size)
;;   (isurp-pattern $pattern $support)
;;
;; Outputs:
;;   (emp-prob-pbs-universe-count $pattern $universe_count)
;;   (emp-prob-pbs-of $pattern $prob)
;;
;; Priority Namespace: warmr_surp s110..s112
;; =============================================================================

(exec (warmr_surp s110 emp_prob_pbs_pattern_size)
  (, (isurp-pattern $pattern $support))
  (O (pure (emp-prob-pbs-pattern-size-of $pattern $size) $size
       (size-atom (' $pattern)))))

(exec (warmr_surp s111 emp_prob_pbs_universe)
  (, (INPUT DB-SIZE $db_size)
     (emp-prob-pbs-pattern-size-of $pattern $size))
  (O (pure (emp-prob-pbs-universe-count $pattern $uc) $uc
       (i64_to_string
         (pow_i64
           (i64_from_string $db_size)
           (i64_from_string $size))))))

(exec (warmr_surp s112 emp_prob_pbs_strength)
  (, (isurp-pattern $pattern $support)
     (emp-prob-pbs-universe-count $pattern $uc))
  (O (pure (emp-prob-pbs-of $pattern $prob) $prob
       (f64_to_string
         (div_f64
           (f64_from_string $support)
           (f64_from_string $uc))))))

