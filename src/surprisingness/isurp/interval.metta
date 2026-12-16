;; =============================================================================
;; src/surprisingness/isurp/interval.metta
;; =============================================================================
;; Purpose:
;;   Constructs the [min, max] probability expectation interval across all
;;   non-trivial partition joint-independence estimates.
;;
;; Input:
;;   (do-ji-prob-of $pattern $partitions $prob_list)
;;
;; Output:
;;   (ji-prob-est-interval-of $pattern $partitions $emin $emax)
;;
;; Priority Namespace: warmr_surp s115..s118
;; =============================================================================

(exec (warmr_surp s115 ji_prob_interval_empty)
  (, (do-ji-prob-of $pattern () ()))
  (O (+ (ji-prob-est-interval-of $pattern () 0.0 0.0))))

(exec (warmr_surp s116 ji_prob_interval_minmax)
  (, (do-ji-prob-of $pattern $partitions $prob_list))
  (O (pure (ji-interval-len $pattern $len) $len (size-atom (' $prob_list)))))

(exec (warmr_surp s117 ji_prob_interval_compute)
  (, (do-ji-prob-of $pattern $partitions $prob_list)
     (ji-interval-len $pattern $len)
     (DEF ji_interval_bounds_fn $bp $bt))
  (O (pure (ji-interval-nonempty? $pattern $ok) $ok
       (gt_i64 (i64_from_string $len) (i64_from_string 0)))
     (+ (exec (warmr_surp s118 ji_interval_bounds) $bp $bt))))

(DEF ji_interval_bounds_fn
  (, (do-ji-prob-of $pattern $partitions $prob_list)
     (ji-interval-nonempty? $pattern true))
  (O (pure (ji-interval-min $pattern $emin) $emin (min-atom (' $prob_list)))
     (pure (ji-interval-max $pattern $emax) $emax (max-atom (' $prob_list)))))

(exec (warmr_surp s119 ji_prob_interval_emit)
  (, (do-ji-prob-of $pattern $partitions $prob_list)
     (ji-interval-min $pattern $emin)
     (ji-interval-max $pattern $emax))
  (O (+ (ji-prob-est-interval-of $pattern $partitions $emin $emax))))
